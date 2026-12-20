//
//  CrazyFlie.swift
//  Crazyflie client
//
//  Modified for Flow deck v2 Hover, Takeoff, Landing & Emergency Stop
//

import UIKit

protocol CrazyFlieCommander {
    var pitch: Float { get }
    var roll: Float { get }
    var thrust: Float { get }
    var yaw: Float { get }
    
    func prepareData()
}

enum CrazyFlieHeader: UInt8 {
    case commander = 0x30
    case genericSetpoint = 0x70
}

enum CrazyFlieState {
    case idle, connected, scanning, connecting, services, characteristics
}

enum HoverFlightPhase {
    case grounded
    case takingOff
    case hovering
    case landing
}

protocol CrazyFlieDelegate: AnyObject {
    func didSend()
    func didUpdate(state: CrazyFlieState)
    func didFail(with title: String, message: String?)
    func didUpdateHover(phase: HoverFlightPhase, targetHeight: Float)
}

open class CrazyFlie: NSObject {
    
    private(set) var state: CrazyFlieState {
        didSet {
            delegate?.didUpdate(state: state)
        }
    }
    private var timer: Timer?
    weak var delegate: CrazyFlieDelegate?
    private(set) var bluetoothLink: BluetoothLink!

    var commander: CrazyFlieCommander?
    weak var leftJoystick: BCJoystickViewModel?
    weak var rightJoystick: BCJoystickViewModel?
    
    // Hover State Machine
    private(set) var hoverPhase: HoverFlightPhase = .grounded {
        didSet {
            delegate?.didUpdateHover(phase: hoverPhase, targetHeight: targetZ)
        }
    }
    private(set) var targetZ: Float = 0.0
    private let defaultTakeoffHeight: Float = 0.45
    private let minHoverHeight: Float = 0.15
    private let maxHoverHeight: Float = 2.00
    private let dt: Float = 0.05 // 20 Hz loop
    
    init(bluetoothLink: BluetoothLink? = BluetoothLink(), delegate: CrazyFlieDelegate?) {
        state = .idle
        self.delegate = delegate
        self.bluetoothLink = bluetoothLink
        super.init()
    
        bluetoothLink?.onStateUpdated { [weak self] (state) in
            guard let self = self else { return }
            switch state {
            case "idle":
                self.hoverPhase = .grounded
                self.targetZ = 0.0
                self.state = .idle
            case "connected":
                self.state = .connected
            case "scanning":
                self.state = .scanning
            case "connecting":
                self.state = .connecting
            case "services":
                self.state = .services
            case "characteristics":
                self.state = .characteristics
            default:
                break
            }
        }
    }
    
    func connect(_ callback: ((Bool) -> Void)?) {
        guard state == .idle else {
            self.disconnect()
            return
        }
        
        self.bluetoothLink.connect(nil, callback: { [weak self] (connected) in
            callback?(connected)
            guard connected else {
                self?.stopTimer()
                
                var title: String
                var body: String?
                
                if self?.bluetoothLink.getError() == "Bluetooth disabled" {
                    title = "Bluetooth disabled"
                    body = "Please enable Bluetooth to connect a Crazyflie"
                } else if self?.bluetoothLink.getError() == "Timeout" {
                    title = "Connection timeout"
                    body = "Could not find Crazyflie"
                } else if self?.bluetoothLink.getError() == "Disconnected" {
                    return
                } else {
                    title = "Error"
                    body = self?.bluetoothLink.getError()
                }
                
                self?.delegate?.didFail(with: title, message: body)
                return
            }
            
            self?.startTimer()
        })
    }
    
    func disconnect() {
        emergencyStop()
        bluetoothLink.disconnect()
        stopTimer()
    }
    
    // MARK: - Hover Actions
    
    func toggleTakeoffLand() {
        guard state == .connected else { return }
        switch hoverPhase {
        case .grounded:
            targetZ = 0.08
            hoverPhase = .takingOff
        case .takingOff, .hovering:
            hoverPhase = .landing
        case .landing:
            hoverPhase = .hovering
        }
    }
    
    func emergencyStop() {
        hoverPhase = .grounded
        targetZ = 0.0
        sendStopPacket()
    }
    
    // MARK: - Private Methods
    
    private func startTimer() {
        stopTimer()
        self.timer = Timer.scheduledTimer(timeInterval: TimeInterval(dt), target: self, selector: #selector(self.updateData), userInfo: nil, repeats: true)
    }
    
    private func stopTimer() {
        if timer != nil {
            timer?.invalidate()
            timer = nil
        }
    }
    
    @objc
    private func updateData(timer: Timer) {
        switch hoverPhase {
        case .grounded:
            guard let commander = commander else { return }
            commander.prepareData()
            sendFlightData(commander.roll, pitch: commander.pitch, thrust: commander.thrust, yaw: commander.yaw)
            
        case .takingOff:
            targetZ += 0.35 * dt // Smoothly climb at 0.35 m/s
            if targetZ >= defaultTakeoffHeight {
                targetZ = defaultTakeoffHeight
                hoverPhase = .hovering
            } else {
                delegate?.didUpdateHover(phase: hoverPhase, targetHeight: targetZ)
            }
            sendHoverSetpoint(vx: 0, vy: 0, yawrate: 0, zDistance: targetZ)
            
        case .hovering:
            let stickInputs = readNormalizedHoverInputs()
            
            // Adjust altitude smoothly when left stick Y is moved
            if abs(stickInputs.climb) > 0.05 {
                targetZ += stickInputs.climb * 0.40 * dt
                targetZ = min(max(targetZ, minHoverHeight), maxHoverHeight)
                delegate?.didUpdateHover(phase: hoverPhase, targetHeight: targetZ)
            }
            
            let maxHorizontalSpeed: Float = 0.50 // m/s indoor safe speed
            let maxYawRate: Float = 120.0        // deg/s
            
            let vx = stickInputs.forward * maxHorizontalSpeed
            let vy = -stickInputs.strafeRight * maxHorizontalSpeed // Crazyflie +Y is left
            let yawrate = stickInputs.yawRight * maxYawRate
            
            sendHoverSetpoint(vx: vx, vy: vy, yawrate: yawrate, zDistance: targetZ)
            
        case .landing:
            targetZ -= 0.25 * dt // Descend gently at 0.25 m/s
            if targetZ <= 0.05 {
                targetZ = 0.0
                hoverPhase = .grounded
                sendStopPacket()
            } else {
                delegate?.didUpdateHover(phase: hoverPhase, targetHeight: targetZ)
                sendHoverSetpoint(vx: 0, vy: 0, yawrate: 0, zDistance: targetZ)
            }
        }
    }
    
    private func readNormalizedHoverInputs() -> (forward: Float, strafeRight: Float, yawRight: Float, climb: Float) {
        guard let left = leftJoystick, let right = rightJoystick else {
            return (0, 0, 0, 0)
        }
        
        // Normalize left Y to -1...1 even when thrustControl == .y (0...1)
        var rawLeftY: Float = 0
        if left.activated {
            if left.thrustControl == .y {
                rawLeftY = (left.y * 2.0) - 1.0
            } else {
                rawLeftY = left.y
            }
        }
        let climb = abs(rawLeftY) > 0.12 ? rawLeftY : 0
        let yawRight = left.activated ? left.x : 0
        
        // Normalize right Y similarly in case user uses Mode 1
        var rawRightY: Float = 0
        if right.activated {
            if right.thrustControl == .y {
                rawRightY = (right.y * 2.0) - 1.0
            } else {
                rawRightY = right.y
            }
        }
        let forward = rawRightY
        let strafeRight = right.activated ? right.x : 0
        
        return (forward, strafeRight, yawRight, climb)
    }
    
    private func sendHoverSetpoint(vx: Float, vy: Float, yawrate: Float, zDistance: Float) {
        var packet = Data()
        packet.append(CrazyFlieHeader.genericSetpoint.rawValue) // 0x70 (Port 7, Ch 0)
        packet.append(0x05)                                     // Type 5: Hover setpoint
        
        var vxVal = vx
        var vyVal = vy
        var yawVal = yawrate
        var zVal = zDistance
        
        withUnsafeBytes(of: &vxVal) { packet.append(contentsOf: $0) }
        withUnsafeBytes(of: &vyVal) { packet.append(contentsOf: $0) }
        withUnsafeBytes(of: &yawVal) { packet.append(contentsOf: $0) }
        withUnsafeBytes(of: &zVal) { packet.append(contentsOf: $0) }
        
        bluetoothLink.sendPacket(packet, callback: nil)
    }
    
    private func sendStopPacket() {
        var packet = Data()
        packet.append(CrazyFlieHeader.genericSetpoint.rawValue) // 0x70 (Port 7, Ch 0)
        packet.append(0x00)                                     // Type 0: Stop motors
        bluetoothLink.sendPacket(packet, callback: nil)
    }
    
    private func sendFlightData(_ roll: Float, pitch: Float, thrust: Float, yaw: Float) {
        let commanderPacket = CommanderPacket(header: CrazyFlieHeader.commander.rawValue, roll: roll, pitch: pitch, yaw: yaw, thrust: UInt16(thrust))
        bluetoothLink.sendPacket(commanderPacket.data, callback: nil)
    }
}
