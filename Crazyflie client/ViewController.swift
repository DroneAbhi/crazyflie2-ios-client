//
//  ViewController.swift
//  Crazyflie client
//

import UIKit

final class ViewController: UIViewController {
    private var leftJoystick: BCJoystick?
    private var rightJoystick: BCJoystick?
    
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
        
        let frame = UIScreen.main.bounds
        
        let leftViewModel = viewModel.leftJoystickProvider
        let leftJoystick = BCJoystick(frame: frame, viewModel: leftViewModel)
        leftViewModel.delegate = leftJoystick
        leftViewModel.add(observer: viewModel)
        leftView.addSubview(leftJoystick)
        self.leftJoystick = leftJoystick
        
        let rightViewModel = viewModel.rightJoystickProvider
        let rightJoystick = BCJoystick(frame: frame, viewModel: rightViewModel)
        rightViewModel.delegate = rightJoystick
        rightViewModel.add(observer: viewModel)
        rightView.addSubview(rightJoystick)
        self.rightJoystick = rightJoystick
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
        guard let viewModel = viewModel else {
            return
        }
        unlockLabel.isHidden = viewModel.bothThumbsOnJoystick
        
        leftJoystick?.hLabel.text = viewModel.leftXTitle
        leftJoystick?.vLabel.text = viewModel.leftYTitle
        rightJoystick?.hLabel.text = viewModel.rightXTitle
        rightJoystick?.vLabel.text = viewModel.rightYTitle
        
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
            guard let viewController = segue.destination as? SettingsViewController else {
                return
            }
            viewController.viewModel = viewModel?.settingsViewModel
        }
    }
}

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
