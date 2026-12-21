//
//  ViewController.swift
//  Crazyflie client
//

import UIKit

final class ViewController: UIViewController {
    private var viewModel: ViewModel?
    private var settingsViewController: SettingsViewController?
    
    private let takeoffLandButton = UIButton(type: .system)
    private let emergencyStopButton = UIButton(type: .system)
    private let hoverStatusLabel = UILabel()
    
    @IBOutlet weak var unlockLabel: UILabel!
    @IBOutlet weak var connectButton: UIButton!
    @IBOutlet weak var settingsButton: UIButton!
    @IBOutlet weak var connectProgress: UIProgressView!
    @IBOutlet weak var leftView: UIView!
    @IBOutlet weak var rightView: UIView!

    override func viewDidLoad() {
        super.viewDidLoad()
        
        if viewModel == nil {
            viewModel = ViewModel()
            viewModel?.delegate = self
        }
        
        setupUI()
        setupHoverControls()
        setupApitorJoysticks()
        viewModel?.updateSettings()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        viewModel?.loadSettings()
        updateUI()
    }
    
    override var prefersStatusBarHidden: Bool {
        return true
    }
    
    // MARK: - IBActions
    
    @IBAction func connectClicked(_ sender: Any) {
        viewModel?.connect()
    }
    
    @IBAction func settingsClicked(_ sender: Any) {
        performSegue(withIdentifier: "settings", sender: nil)
    }
    
    @objc private func takeoffLandClicked() {
        viewModel?.toggleTakeoffLand()
    }
    
    @objc private func emergencyStopClicked() {
        viewModel?.emergencyStop()
    }
    
    // MARK: - Private
    
    private func setupUI() {
        guard let viewModel = viewModel else { return }
        connectProgress.progress = 0
        
        connectButton.layer.borderColor = connectButton.tintColor.cgColor
        settingsButton.layer.borderColor = settingsButton.tintColor.cgColor
        
        // Remove old BCJoystick views and hide the two-thumb unlock prompt
        leftView.subviews.forEach { $0.removeFromSuperview() }
        rightView.subviews.forEach { $0.removeFromSuperview() }
        unlockLabel.isHidden = true
        
        viewModel.leftJoystickProvider.add(observer: viewModel)
        viewModel.rightJoystickProvider.add(observer: viewModel)
    }
    
    private func setupApitorJoysticks() {
        // Left Joystick: Throttle / Altitude (Y) & Yaw (X)
        let leftStick = ApitorJoystickView(accentColor: UIColor.systemCyan, labelText: "ALT / YAW")
        leftStick.onMove = { [weak self] x, y in
            self?.viewModel?.leftJoystickProvider.update(x: x, y: y)
        }
        leftView.addSubview(leftStick)
        
        // Right Joystick: Pitch (Y) & Roll (X)
        let rightStick = ApitorJoystickView(accentColor: UIColor.systemBlue, labelText: "PITCH / ROLL")
        rightStick.onMove = { [weak self] x, y in
            self?.viewModel?.rightJoystickProvider.update(x: x, y: y)
        }
        rightView.addSubview(rightStick)
        
        let padSize: CGFloat = 210
        NSLayoutConstraint.activate([
            leftStick.centerXAnchor.constraint(equalTo: leftView.centerXAnchor),
            leftStick.centerYAnchor.constraint(equalTo: leftView.centerYAnchor, constant: 20),
            leftStick.widthAnchor.constraint(equalToConstant: padSize),
            leftStick.heightAnchor.constraint(equalToConstant: padSize),
            
            rightStick.centerXAnchor.constraint(equalTo: rightView.centerXAnchor),
            rightStick.centerYAnchor.constraint(equalTo: rightView.centerYAnchor, constant: 20),
            rightStick.widthAnchor.constraint(equalToConstant: padSize),
            rightStick.heightAnchor.constraint(equalToConstant: padSize)
        ])
    }
    
    private func setupHoverControls() {
        // Takeoff / Land Button
        takeoffLandButton.translatesAutoresizingMaskIntoConstraints = false
        takeoffLandButton.setTitle("Takeoff", for: .normal)
        takeoffLandButton.setTitleColor(.white, for: .normal)
        takeoffLandButton.backgroundColor = UIColor.systemGreen
        takeoffLandButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        takeoffLandButton.layer.cornerRadius = 8
        takeoffLandButton.addTarget(self, action: #selector(takeoffLandClicked), for: .touchUpInside)
        view.addSubview(takeoffLandButton)
        
        // Emergency Stop Button
        emergencyStopButton.translatesAutoresizingMaskIntoConstraints = false
        emergencyStopButton.setTitle("STOP", for: .normal)
        emergencyStopButton.setTitleColor(.white, for: .normal)
        emergencyStopButton.backgroundColor = UIColor.systemRed
        emergencyStopButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        emergencyStopButton.layer.cornerRadius = 8
        emergencyStopButton.addTarget(self, action: #selector(emergencyStopClicked), for: .touchUpInside)
        view.addSubview(emergencyStopButton)
        
        // Hover Height / Status Label
        hoverStatusLabel.translatesAutoresizingMaskIntoConstraints = false
        hoverStatusLabel.text = "Grounded"
        hoverStatusLabel.textColor = .white
        hoverStatusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        hoverStatusLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 14, weight: .semibold)
        hoverStatusLabel.textAlignment = .center
        hoverStatusLabel.layer.cornerRadius = 6
        hoverStatusLabel.clipsToBounds = true
        view.addSubview(hoverStatusLabel)
        
        NSLayoutConstraint.activate([
            takeoffLandButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: -60),
            takeoffLandButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            takeoffLandButton.widthAnchor.constraint(equalToConstant: 110),
            takeoffLandButton.heightAnchor.constraint(equalToConstant: 40),
            
            emergencyStopButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: 60),
            emergencyStopButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            emergencyStopButton.widthAnchor.constraint(equalToConstant: 90),
            emergencyStopButton.heightAnchor.constraint(equalToConstant: 40),
            
            hoverStatusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hoverStatusLabel.topAnchor.constraint(equalTo: takeoffLandButton.bottomAnchor, constant: 8),
            hoverStatusLabel.widthAnchor.constraint(equalToConstant: 180),
            hoverStatusLabel.heightAnchor.constraint(equalToConstant: 26)
        ])
    }
    
    fileprivate func updateUI() {
        guard let viewModel = viewModel else { return }
        unlockLabel.isHidden = true
        
        connectProgress.setProgress(viewModel.progress, animated: true)
        connectButton.setTitle(viewModel.topButtonTitle, for: .normal)
        
        takeoffLandButton.setTitle(viewModel.hoverButtonTitle, for: .normal)
        takeoffLandButton.isEnabled = viewModel.isConnected
        takeoffLandButton.alpha = viewModel.isConnected ? 1.0 : 0.4
        takeoffLandButton.backgroundColor = viewModel.isHoveringActive ? UIColor.systemOrange : UIColor.systemGreen
        hoverStatusLabel.text = viewModel.hoverStatusText
    }
    
    // MARK: - Navigation
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "settings" {
            guard let viewController = segue.destination as? SettingsViewController else { return }
            viewController.viewModel = viewModel?.settingsViewModel
        }
    }
}

// MARK: - Apitor-Style Virtual Joystick View

private final class ApitorJoystickView: UIView {
    var onMove: ((Float, Float) -> Void)?
    
    private let baseRing = UIView()
    private let innerRing = UIView()
    private let thumbKnob = UIView()
    private let titleLabel = UILabel()
    private let accentColor: UIColor
    
    init(accentColor: UIColor, labelText: String) {
        self.accentColor = accentColor
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isMultipleTouchEnabled = false
        setupAppearance(labelText: labelText)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupAppearance(labelText: String) {
        baseRing.translatesAutoresizingMaskIntoConstraints = false
        baseRing.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        baseRing.layer.borderWidth = 2.5
        baseRing.layer.borderColor = accentColor.withAlphaComponent(0.65).cgColor
        baseRing.isUserInteractionEnabled = false
        addSubview(baseRing)
        
        innerRing.translatesAutoresizingMaskIntoConstraints = false
        innerRing.backgroundColor = .clear
        innerRing.layer.borderWidth = 1.0
        innerRing.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        innerRing.isUserInteractionEnabled = false
        addSubview(innerRing)
        
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = labelText
        titleLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        titleLabel.textColor = UIColor.white.withAlphaComponent(0.6)
        titleLabel.textAlignment = .center
        addSubview(titleLabel)
        
        thumbKnob.backgroundColor = accentColor
        thumbKnob.layer.borderWidth = 3.0
        thumbKnob.layer.borderColor = UIColor.white.cgColor
        thumbKnob.layer.shadowColor = accentColor.cgColor
        thumbKnob.layer.shadowOpacity = 0.7
        thumbKnob.layer.shadowRadius = 8
        thumbKnob.layer.shadowOffset = .zero
        thumbKnob.isUserInteractionEnabled = false
                addSubview(thumbKnob)
        
        NSLayoutConstraint.activate([
            baseRing.topAnchor.constraint(equalTo: topAnchor),
            baseRing.leadingAnchor.constraint(equalTo: leadingAnchor),
            baseRing.trailingAnchor.constraint(equalTo: trailingAnchor),
            baseRing.bottomAnchor.constraint(equalTo: bottomAnchor),
            
            innerRing.centerXAnchor.constraint(equalTo: centerXAnchor),
            innerRing.centerYAnchor.constraint(equalTo: centerYAnchor),
            innerRing.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.55),
            innerRing.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 0.55),
            
            titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        ])
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        baseRing.layer.cornerRadius = bounds.width / 2
        innerRing.layer.cornerRadius = innerRing.bounds.width / 2
        
        let knobSize: CGFloat = 68
        thumbKnob.bounds = CGRect(x: 0, y: 0, width: knobSize, height: knobSize)
        thumbKnob.layer.cornerRadius = knobSize / 2
        if thumbKnob.center == .zero {
            thumbKnob.center = CGPoint(x: bounds.midX, y: bounds.midY)
        }
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        updateStickPosition(touch.location(in: self))
    }
    
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        updateStickPosition(touch.location(in: self))
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        resetStick()
    }
    
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        resetStick()
    }
    
    private func updateStickPosition(_ point: CGPoint) {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let maxRadius = (bounds.width / 2) - (thumbKnob.bounds.width / 2)
        
        var dx = point.x - center.x
        var dy = point.y - center.y
        let distance = hypot(dx, dy)
        
        if distance > maxRadius {
            dx = (dx / distance) * maxRadius
            dy = (dy / distance) * maxRadius
        }
        
        thumbKnob.center = CGPoint(x: center.x + dx, y: center.y + dy)
        
        let normX = Float(dx / maxRadius)
        let normY = Float(-dy / maxRadius)
        onMove?(normX, normY)
    }
    
    private func resetStick() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        UIView.animate(withDuration: 0.12, delay: 0, options: .curveEaseOut) {
            self.thumbKnob.center = center
        }
        onMove?(0.0, 0.0)
    }
}

// MARK: - ViewModelDelegate

extension ViewController: ViewModelDelegate {
    func signalUpdate() {
        updateUI()
    }
    
    func signalFailed(with title: String, message: String?) {
        let alert = UIAlertController(title: title,
                                      message: message,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ok",
                                      style: .default,
                                      handler: { [weak alert] _ in
            alert?.dismiss(animated: true, completion: nil)
        }))
        present(alert, animated: true, completion: nil)
    }
}

