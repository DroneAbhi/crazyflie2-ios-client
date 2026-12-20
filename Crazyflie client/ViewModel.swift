//
//  ViewModel.swift
//  Crazyflie client
//

import Foundation

protocol ViewModelDelegate: AnyObject {
    func signalUpdate()
    func signalFailed(with title: String, message: String?)
}

final class ViewModel {
    weak var delegate: ViewModelDelegate?
    let leftJoystickProvider: BCJoystickViewModel
    let rightJoystickProvider: BCJoystickViewModel
    
    private var motionLink: MotionLink?
    private var crazyFlie: CrazyFlie?
    private var sensitivity: Sensitivity = .slow
    private var controlMode: ControlMode = ControlMode.current ?? .mode1
    
    fileprivate(set) var progress: Float = 0
    fileprivate(set) var topButtonTitle: String
    fileprivate(set) var hoverButtonTitle: String = "Takeoff"
    fileprivate(set) var hoverStatusText: String = "Grounded"
    fileprivate(set) var isHoveringActive: Bool = false
    fileprivate(set) var isConnected: Bool = false
    
    init() {
        topButtonTitle = "Connect"
        
        leftJoystickProvider = BCJoystickViewModel()
        rightJoystickProvider = BCJoystickViewModel(deadbandX: 0.1, vLabelLeft: true)
        
        leftJoystickProvider.add(observer: self)
        rightJoystickProvider.add(observer: self)
        
        crazyFlie = CrazyFlie(delegate: self)
        crazyFlie?.leftJoystick = leftJoystickProvider
        crazyFlie?.rightJoystick = rightJoystickProvider
        loadDefaults()
    }
    
    deinit {
        leftJoystickProvider.remove(observer: self)
        rightJoystickProvider.remove(observer: self)
    }
    
    var leftXTitle: String? {
        return isHoveringActive ? "Yaw" : title(at: 0)
    }
    var rightXTitle: String? {
        return isHoveringActive ? "Left / Right" : title(at: 2)
    }
    var leftYTitle: String? {
        return isHoveringActive ? "Height" : title(at: 1)
    }
    var rightYTitle: String? {
        return isHoveringActive ? "Fwd / Back" : title(at: 3)
    }
    
    var bothThumbsOnJoystick: Bool {
        if isHoveringActive {
            return true // Hide "Place both thumbs" warning while hovering hands-free
        }
        return leftJoystickProvider.activated && rightJoystickProvider.activated
    }
    
    lazy var settingsViewModel: SettingsViewModel? = {
        guard let bluetoothLink = self.crazyFlie?.bluetoothLink else {
            return nil
        }
        let settings = SettingsViewModel(sensitivity: self.sensitivity, controlMode: self.controlMode, bluetoothLink: bluetoothLink)
        settings.add(observer: self)
        return settings
    }()
    
    // MARK: - Public Methods
    
    func loadSettings() {
        
    }
    
    func connect() {
        crazyFlie?.connect(nil)
    }
    
    func toggleTakeoffLand() {
        crazyFlie?.toggleTakeoffLand()
    }
    
    func emergencyStop() {
        crazyFlie?.emergencyStop()
    }
    
    // MARK: - Private Methods
    
    private func title(at index: Int) -> String? {
        guard controlMode.titles.indices.contains(index) else { return nil }
        return controlMode.titles[index]
    }
    
    private func startMotionUpdate() {
        if motionLink == nil {
            motionLink = MotionLink()
        }
        motionLink?.startDeviceMotionUpdates()
        motionLink?.startAccelerometerUpdates()
    }
    
    private func stopMotionUpdate() {
        motionLink?.stopDeviceMotionUpdates()
        motionLink?.stopAccelerometerUpdates()
    }
    
    private func loadDefaults() {
        guard let url = Bundle.main.url(forResource: "DefaultPreferences", withExtension: "plist"),
            let defaultPrefs = NSDictionary(contentsOf: url) else {
                return
        }
        let defaults = UserDefaults.standard
        defaults.register(defaults: defaultPrefs as! [String : Any])
        defaults.synchronize()
        
        updateSettings()
    }
    
    func updateSettings() {
        if controlMode == .tilt,
            MotionLink().canAccessMotion {
            startMotionUpdate()
        }
        else {
            stopMotionUpdate()
        }
        
        applyCommander()
    }
    
    fileprivate func calibrateMotionIfNeeded() {
        if leftJoystickProvider.touchesChanged || rightJoystickProvider.touchesChanged, controlMode == .tilt {
            motionLink?.calibrate()
        }
    }
    
    fileprivate func changed(controlMode: ControlMode) {
        self.controlMode = controlMode
        updateSettings()
    }
    
    private func applyCommander() {
        crazyFlie?.commander = controlMode.commander(
            leftJoystick: leftJoystickProvider,
            rightJoystick: rightJoystickProvider,
            motionLink: motionLink,
            settings: sensitivity.settings)
    }
    
    fileprivate func updateWith(state: CrazyFlieState) {
        topButtonTitle = "Cancel"
        isConnected = false
        switch state {
        case .idle:
            progress = 0
            topButtonTitle = "Connect"
        case .scanning:
            progress = 0
        case .connecting:
            progress = 0.25
        case .services:
            progress = 0.5
        case .characteristics:
            progress = 0.75
        case .connected:
            progress = 1
            topButtonTitle = "Disconnect"
            isConnected = true
        }
    }
}

extension ViewModel: BCJoystickViewModelObserver {
    func didUpdateState() {
        calibrateMotionIfNeeded()
        delegate?.signalUpdate()
    }
}

extension ViewModel: SettingsViewModelObserver {
    func didUpdate(controlMode: ControlMode) {
        changed(controlMode: controlMode)
    }
}

// MARK: - Crazyflie
extension ViewModel: CrazyFlieDelegate {
    func didSend() {
        
    }
    
    func didUpdate(state: CrazyFlieState) {
        updateWith(state: state)
        delegate?.signalUpdate()
    }
    
    func didFail(with title: String, message: String?) {
        delegate?.signalFailed(with: title, message: message)
    }
    
    func didUpdateHover(phase: HoverFlightPhase, targetHeight: Float) {
        switch phase {
        case .grounded:
            isHoveringActive = false
            hoverButtonTitle = "Takeoff"
            hoverStatusText = "Grounded"
        case .takingOff:
            isHoveringActive = true
            hoverButtonTitle = "Land"
            hoverStatusText = String(format: "Taking off: %.2fm", targetHeight)
        case .hovering:
            isHoveringActive = true
            hoverButtonTitle = "Land"
            hoverStatusText = String(format: "Hover: %.2fm", targetHeight)
        case .landing:
            isHoveringActive = true
            hoverButtonTitle = "Hover"
            hoverStatusText = String(format: "Landing: %.2fm", targetHeight)
        }
        delegate?.signalUpdate()
    }
}
