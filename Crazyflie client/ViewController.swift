import UIKit

final class ViewController: UIViewController {
    private var viewModel: ViewModel?
    private var settingsViewController: SettingsViewController?
    
    private var leftStick: ApitorJoystickView?
    private var rightStick: ApitorJoystickView?
    
    private let takeoffLandButton = UIButton(type: .system)
    private let emergencyStopButton = UIButton(type: .system)
    private let hoverStatusLabel = UILabel()
    private let speedSegment = UISegmentedControl(items: ["SLOW 30%", "NORM 60%", "FAST 100%"])
    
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
        setupDarkCockpitTheme()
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
    
    override var prefersStatusBarHidden: Bool { return true }
    override var preferredStatusBarStyle: UIStatusBarStyle { return .lightContent }
    
    @IBAction func connectClicked(_ sender: Any) { viewModel?.connect() }
    @IBAction func settingsClicked(_ sender: Any) { performSegue(withIdentifier: "settings", sender: nil) }
    @objc private func takeoffLandClicked() { viewModel?.toggleTakeoffLand() }
    @objc private func emergencyStopClicked() { viewModel?.emergencyStop() }
    
    @objc private func speedChanged(_ sender: UISegmentedControl) {
        let scales: [Float] = [0.3, 0.6, 1.0]
        let selectedScale = scales[sender.selectedSegmentIndex]
        leftStick?.speedMultiplier = selectedScale
        rightStick?.speedMultiplier = selectedScale
    }
    
    private func setupDarkCockpitTheme() {
        view.backgroundColor = UIColor(red: 0.06, green: 0.08, blue: 0.12, alpha: 1.0)
        leftView.backgroundColor = .clear
        rightView.backgroundColor = .clear
        [connectButton, settingsButton].forEach { btn in
            btn?.backgroundColor = UIColor.white.withAlphaComponent(0.08)
            btn?.setTitleColor(.white, for: .normal)
            btn?.layer.cornerRadius = 10
            btn?.layer.borderWidth = 1.2
            btn?.layer.borderColor = UIColor.systemCyan.withAlphaComponent(0.5).cgColor
        }
    }
    
    private func setupUI() {
        guard let viewModel = viewModel else { return }
        connectProgress.progress = 0
        connectProgress.progressTintColor = UIColor.systemCyan
        leftView.subviews.forEach { $0.removeFromSuperview() }
        rightView.subviews.forEach { $0.removeFromSuperview() }
        unlockLabel.isHidden = true
        viewModel.leftJoystickProvider.add(observer: viewModel)
        viewModel.rightJoystickProvider.add(observer: viewModel)
    }
    
    private func setupApitorJoysticks() {
        let left = ApitorJoystickView(accentColor: UIColor.systemCyan, labelText: "ALT / YAW")
        left.onMove = { [weak self] x, y in
            self?.viewModel?.leftJoystickProvider.update(x: x, y: y)
        }
        leftView.addSubview(left)
        self.leftStick = left
        
        let right = ApitorJoystickView(accentColor: UIColor.systemBlue, labelText: "PITCH / ROLL")
        right.onMove = { [weak self] x, y in
            self?.viewModel?.rightJoystickProvider.update(x: x, y: y)
        }
        rightView.addSubview(right)
        self.rightStick = right
        
        let padSize: CGFloat = 215
        NSLayoutConstraint.activate([
            left.centerXAnchor.constraint(equalTo: leftView.centerXAnchor),
            left.centerYAnchor.constraint(equalTo: leftView.centerYAnchor, constant: 24),
            left.widthAnchor.constraint(equalToConstant: padSize),
            left.heightAnchor.constraint(equalToConstant: padSize),
            right.centerXAnchor.constraint(equalTo: rightView.centerXAnchor),
            right.centerYAnchor.constraint(equalTo: rightView.centerYAnchor, constant: 24),
            right.widthAnchor.constraint(equalToConstant: padSize),
            right.heightAnchor.constraint(equalToConstant: padSize)
        ])
    }
        private func setupHoverControls() {
        takeoffLandButton.translatesAutoresizingMaskIntoConstraints = false
        takeoffLandButton.setTitle("Takeoff", for: .normal)
        takeoffLandButton.setTitleColor(.white, for: .normal)
        takeoffLandButton.backgroundColor = UIColor.systemGreen
        takeoffLandButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        takeoffLandButton.layer.cornerRadius = 10
        takeoffLandButton.addTarget(self, action: #selector(takeoffLandClicked), for: .touchUpInside)
        view.addSubview(takeoffLandButton)
        
        emergencyStopButton.translatesAutoresizingMaskIntoConstraints = false
        emergencyStopButton.setTitle("STOP", for: .normal)
        emergencyStopButton.setTitleColor(.white, for: .normal)
        emergencyStopButton.backgroundColor = UIColor.systemRed
        emergencyStopButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        emergencyStopButton.layer.cornerRadius = 10
        emergencyStopButton.addTarget(self, action: #selector(emergencyStopClicked), for: .touchUpInside)
        view.addSubview(emergencyStopButton)
        
        hoverStatusLabel.translatesAutoresizingMaskIntoConstraints = false
        hoverStatusLabel.text = "Grounded"
        hoverStatusLabel.textColor = .white
        hoverStatusLabel.backgroundColor = UIColor.white.withAlphaComponent(0.1)
        hoverStatusLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        hoverStatusLabel.textAlignment = .center
        hoverStatusLabel.layer.cornerRadius = 8
        hoverStatusLabel.layer.borderWidth = 1
        hoverStatusLabel.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor
        hoverStatusLabel.clipsToBounds = true
        view.addSubview(hoverStatusLabel)
        
        speedSegment.translatesAutoresizingMaskIntoConstraints = false
        speedSegment.selectedSegmentIndex = 1
        speedSegment.backgroundColor = UIColor.white.withAlphaComponent(0.1)
        speedSegment.selectedSegmentTintColor = UIColor.systemCyan
        speedSegment.setTitleTextAttributes([.foregroundColor: UIColor.white, .font: UIFont.boldSystemFont(ofSize: 11)], for: .normal)
        speedSegment.setTitleTextAttributes([.foregroundColor: UIColor.black, .font: UIFont.boldSystemFont(ofSize: 11)], for: .selected)
        speedSegment.addTarget(self, action: #selector(speedChanged(_:)), for: .valueChanged)
        view.addSubview(speedSegment)
        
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
            hoverStatusLabel.widthAnchor.constraint(equalToConstant: 210),
            hoverStatusLabel.heightAnchor.constraint(equalToConstant: 26),
            speedSegment.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            speedSegment.topAnchor.constraint(equalTo: hoverStatusLabel.bottomAnchor, constant: 8),
            speedSegment.widthAnchor.constraint(equalToConstant: 240),
            speedSegment.heightAnchor.constraint(equalToConstant: 28)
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
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "settings" {
            guard let viewController = segue.destination as? SettingsViewController else { return }
            viewController.viewModel = viewModel?.settingsViewModel
        }
    }
}

extension ViewController: ViewModelDelegate {
    func signalUpdate() { updateUI() }
    func signalFailed(with title: String, message: String?) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Ok", style: .default) { [weak alert] _ in alert?.dismiss(animated: true) })
        present(alert, animated: true)
    }
}
private final class ApitorJoystickView: UIView {
    var onMove: ((Float, Float) -> Void)?
    var speedMultiplier: Float = 0.6
    
    private let baseRing = UIView()
    private let innerRing = UIView()
    private let crosshairH = UIView()
    private let crosshairV = UIView()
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
    
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    
    private func setupAppearance(labelText: String) {
        baseRing.translatesAutoresizingMaskIntoConstraints = false
        baseRing.backgroundColor = UIColor.white.withAlphaComponent(0.05)
        baseRing.layer.borderWidth = 2.5
        baseRing.layer.borderColor = accentColor.withAlphaComponent(0.75).cgColor
        baseRing.isUserInteractionEnabled = false
        addSubview(baseRing)
        
        innerRing.translatesAutoresizingMaskIntoConstraints = false
        innerRing.backgroundColor = .clear
        innerRing.layer.borderWidth = 1.0
        innerRing.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        innerRing.isUserInteractionEnabled = false
        addSubview(innerRing)
        
        [crosshairH, crosshairV].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            $0.backgroundColor = UIColor.white.withAlphaComponent(0.12)
            $0.isUserInteractionEnabled = false
            addSubview($0)
        }
        
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = labelText
        titleLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        titleLabel.textColor = UIColor.white.withAlphaComponent(0.65)
        titleLabel.textAlignment = .center
        addSubview(titleLabel)
        
        thumbKnob.backgroundColor = accentColor
        thumbKnob.layer.borderWidth = 3.0
        thumbKnob.layer.borderColor = UIColor.white.cgColor
        thumbKnob.layer.shadowColor = accentColor.cgColor
        thumbKnob.layer.shadowOpacity = 0.8
        thumbKnob.layer.shadowRadius = 10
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
            crosshairH.centerXAnchor.constraint(equalTo: centerXAnchor),
            crosshairH.centerYAnchor.constraint(equalTo: centerYAnchor),
            crosshairH.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.8),
            crosshairH.heightAnchor.constraint(equalToConstant: 1),
            crosshairV.centerXAnchor.constraint(equalTo: centerXAnchor),
            crosshairV.centerYAnchor.constraint(equalTo: centerYAnchor),
            crosshairV.widthAnchor.constraint(equalToConstant: 1),
            crosshairV.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 0.8),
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
        if thumbKnob.center == .zero { thumbKnob.center = CGPoint(x: bounds.midX, y: bounds.midY) }
    }
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = touches.first { updateStick(t.location(in: self)) }
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = touches.first { updateStick(t.location(in: self)) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { resetStick() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { resetStick() }
    
    private func updateStick(_ point: CGPoint) {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let maxRadius = (bounds.width / 2) - (thumbKnob.bounds.width / 2)
        var dx = point.x - center.x
        var dy = point.y - center.y
        let dist = hypot(dx, dy)
        if dist > maxRadius {
            dx = (dx / dist) * maxRadius
            dy = (dy / dist) * maxRadius
        }
        thumbKnob.center = CGPoint(x: center.x + dx, y: center.y + dy)
        var normX = Float(dx / maxRadius)
        var normY = Float(-dy / maxRadius)
        if hypot(normX, normY) < 0.08 {
            normX = 0.0; normY = 0.0
        } else {
            normX *= speedMultiplier; normY *= speedMultiplier
        }
        onMove?(normX, normY)
    }
    
    private func resetStick() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        UIView.animate(withDuration: 0.12) { self.thumbKnob.center = center }
        onMove?(0.0, 0.0)
    }
}


