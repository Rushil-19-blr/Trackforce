//
//  ContentViewModel.swift
//  OMSDemo
//
//  Created by Takuto Nakamura on 2024/03/02.
//

import OpenMultitouchSupport
import SwiftUI
import AppKit
import ServiceManagement

enum GuidedMeasurementStep: Equatable {
    case baseline
    case placeObject
    case stabilizing
    case result
}

enum ForceVisualisationMode: String, CaseIterable, Identifiable {
    case combined = "Combined"
    case fabric = "Fabric"
    case spray = "Spray"

    var id: Self { self }
}

struct PressurePaintSample: Identifiable, Sendable {
    let id = UUID()
    let x: Double
    let y: Double
    let pressure: Float
    let radiusSeed: Double
    let hue: Double
    let age: TimeInterval
}

// MARK: - Force Touch Shortcuts

enum ShortcutAction: Equatable, Codable {
    case launchApp(bundleIdentifier: String, appName: String)
    case pasteText(text: String)
    case runMacShortcut(name: String)
    case runAppleScript(source: String)

    var displayName: String {
        switch self {
        case .launchApp(_, let appName): return appName
        case .pasteText(let text):
            let preview = text.prefix(30)
            return "Paste: \(preview)\(text.count > 30 ? "…" : "")"
        case .runMacShortcut(let name):
            return "Shortcut: \(name)"
        case .runAppleScript(let source):
            let preview = source.trimmingCharacters(in: .whitespacesAndNewlines).prefix(25)
            return "Script: \(preview)\(source.count > 25 ? "…" : "")"
        }
    }

    static func == (lhs: ShortcutAction, rhs: ShortcutAction) -> Bool {
        switch (lhs, rhs) {
        case (.launchApp(let a, _), .launchApp(let b, _)): return a == b
        case (.pasteText(let a), .pasteText(let b)): return a == b
        case (.runMacShortcut(let a), .runMacShortcut(let b)): return a == b
        case (.runAppleScript(let a), .runAppleScript(let b)): return a == b
        default: return false
        }
    }
}

struct ForceTouchShortcut: Identifiable, Codable {
    let id: UUID
    var keyCharacter: String
    var action: ShortcutAction
    var pressureThreshold: Float
    var isEnabled: Bool

    var appName: String { action.displayName }

    init(keyCharacter: String, action: ShortcutAction, pressureThreshold: Float = 150.0, isEnabled: Bool = true) {
        self.id = UUID()
        self.keyCharacter = keyCharacter
        self.action = action
        self.pressureThreshold = pressureThreshold
        self.isEnabled = isEnabled
    }

    // Legacy convenience
    init(keyCharacter: String, appName: String, bundleIdentifier: String, pressureThreshold: Float = 150.0, isEnabled: Bool = true) {
        self.id = UUID()
        self.keyCharacter = keyCharacter
        self.action = .launchApp(bundleIdentifier: bundleIdentifier, appName: appName)
        self.pressureThreshold = pressureThreshold
        self.isEnabled = isEnabled
    }

    enum CodingKeys: String, CodingKey {
        case id, keyCharacter, action, pressureThreshold, isEnabled
    }
}

// MARK: - Workflow Models

enum WorkflowStepType: String, Codable, CaseIterable, Identifiable {
    case launchApp = "Launch App"
    case openURL = "Open URL"
    case runAppleScript = "Run AppleScript"
    case runMacShortcut = "Run Shortcut"
    case pasteText = "Paste Text"
    case delay = "Wait"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .launchApp: return "app.fill"
        case .openURL: return "globe"
        case .runAppleScript: return "applescript.fill"
        case .runMacShortcut: return "square.2.layers.3d.bottom.filled"
        case .pasteText: return "doc.on.clipboard"
        case .delay: return "clock.fill"
        }
    }
}

struct WorkflowStep: Identifiable, Codable {
    let id: UUID
    var type: WorkflowStepType
    var value: String // bundleID, URL, script text, shortcut name, paste text, or delay seconds
    var displayLabel: String // Human-readable label
    
    init(type: WorkflowStepType, value: String, displayLabel: String) {
        self.id = UUID()
        self.type = type
        self.value = value
        self.displayLabel = displayLabel
    }
}

enum WorkflowTriggerType: String, Codable, CaseIterable, Identifiable {
    case forceKey = "Force Touch Key"
    case corner = "Corner Swipe"
    case gesture = "Gesture"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .forceKey: return "command.circle.fill"
        case .corner: return "rectangle.inset.topleft.filled"
        case .gesture: return "scribble.variable"
        }
    }
}

struct WorkflowTrigger: Codable, Equatable {
    var type: WorkflowTriggerType
    var value: String // key character, corner name, or gesture template name
    
    var displayName: String {
        switch type {
        case .forceKey: return "Key [\(value)]"
        case .corner:
            let pretty = value.replacingOccurrences(of: "top", with: "Top ").replacingOccurrences(of: "bottom", with: "Bottom ").replacingOccurrences(of: "Left", with: "Left").replacingOccurrences(of: "Right", with: "Right")
            return "\(pretty) Corner"
        case .gesture: return "Gesture: \(value)"
        }
    }
}

struct Workflow: Identifiable, Codable {
    let id: UUID
    var name: String
    var steps: [WorkflowStep]
    var trigger: WorkflowTrigger
    var isEnabled: Bool
    
    init(name: String, steps: [WorkflowStep], trigger: WorkflowTrigger, isEnabled: Bool = true) {
        self.id = UUID()
        self.name = name
        self.steps = steps
        self.trigger = trigger
        self.isEnabled = isEnabled
    }
    
    var stepsPreview: String {
        steps.map { $0.displayLabel }.joined(separator: " → ")
    }
}

// MARK: - Native Shortcut Assignment

struct NativeShortcutBinding: Identifiable, Codable {
    let id: UUID
    var shortcutName: String
    var trigger: WorkflowTrigger
    var isEnabled: Bool
    
    init(shortcutName: String, trigger: WorkflowTrigger, isEnabled: Bool = true) {
        self.id = UUID()
        self.shortcutName = shortcutName
        self.trigger = trigger
        self.isEnabled = isEnabled
    }
}

// MARK: - Installed App Info


struct InstalledAppInfo: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let bundleIdentifier: String
    let url: URL

    func hash(into hasher: inout Hasher) { hasher.combine(bundleIdentifier) }
    static func == (lhs: InstalledAppInfo, rhs: InstalledAppInfo) -> Bool { lhs.bundleIdentifier == rhs.bundleIdentifier }
}

@MainActor
final class ContentViewModel: ObservableObject {
    @Published var touchData = [OMSTouchData]()
    @Published var isListening: Bool = false
    @Published var availableDevices = [OMSDeviceInfo]()
    @Published var selectedDevice: OMSDeviceInfo?
    @Published var isHapticEnabled: Bool = false
    @Published var statusMessage: String = "Ready"
    @Published var guidedStep: GuidedMeasurementStep = .baseline
    @Published var guidedProgress: Double = 0
    @Published var baselinePressure: Float = 0
    @Published var objectPressure: Float = 0
    @Published var comparisonEmoji: String = "scalemass"
    @Published var comparisonText: String = "Waiting for a stable measurement"
    @Published var estimatedWeightGrams: Float = 0
    @Published var visualisationMode: ForceVisualisationMode = .combined
    @Published var is3DView: Bool = true
    @Published var pressurePaintSamples = [PressurePaintSample]()
    
    // Internal shadow state for lag-free background access
    private var _internalTabIndex: Int = 0
    private var _internalVisualisationActive: Bool = false
    private var _internalLatestPressure: Float = 0
    private var _internalLatestTouchData: [OMSTouchData] = []
    private var lastUIUpdateTime: CFAbsoluteTime = 0

    // MARK: - Navigation
    @Published var showExperimentalView: Bool = false
    @Published var selectedMainTab: Int = 0 {
        didSet { _internalTabIndex = selectedMainTab }
    }

    // MARK: - Onboarding & Permissions
    @Published var hasCompletedOnboarding: Bool = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding")
            UserDefaults.standard.synchronize()
        }
    }
    @Published var accessibilityGranted: Bool = false
    @Published var inputMonitoringGranted: Bool = false

    @Published var isLaunchAtLoginEnabled: Bool = {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }() {
        didSet {
            if #available(macOS 13.0, *) {
                do {
                    if isLaunchAtLoginEnabled {
                        if SMAppService.mainApp.status != .enabled {
                            try SMAppService.mainApp.register()
                        }
                    } else {
                        if SMAppService.mainApp.status == .enabled {
                            try SMAppService.mainApp.unregister()
                        }
                    }
                } catch {
                    print("Failed to update launch at login: \(error.localizedDescription)")
                }
            }
        }
    }

    func checkPermissions() {
        accessibilityGranted = AXIsProcessTrusted()
        // Input Monitoring: we check by attempting to create a CGEvent tap
        // If it succeeds, permission is granted
        let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: CGEventMask(1 << CGEventType.mouseMoved.rawValue), callback: { _, _, event, _ in Unmanaged.passRetained(event) }, userInfo: nil)
        inputMonitoringGranted = (tap != nil)
    }

    // MARK: - AI Assistant State
    @Published var aiChatHistory: [AIChatMessage] = [
        AIChatMessage(text: "Hi! I'm your TrackForce AI Assistant. Tell me what kind of shortcut you'd like to create, for example:\n\n\"When I swipe inward from top right corner it should open Safari.\"", isUser: false)
    ]
    @Published var isThinkingAI: Bool = false
    @Published var lastAIAppliedShortcut: String? = nil
    @Published var lastAIWorkflowID: UUID? = nil
    @Published var expandedWorkflowID: UUID? = nil

    // MARK: - Force Graph
    @Published var forceHistory: [Float] = Array(repeating: 0, count: 200)
    private let maxForceHistoryCount = 200

    // MARK: - Smoothed & Peak Pressure
    @Published var smoothedPressure: Float = 0
    @Published var sessionPeakPressure: Float = 0
    private let smoothingAlpha: Float = 0.35

    // MARK: - Shortcuts
    @Published var shortcuts: [ForceTouchShortcut] = [] {
        didSet { saveShortcuts() }
    }
    @Published var isMonitoringShortcuts: Bool = false
    @Published var shortcutFeedback: String? = nil
    private nonisolated(unsafe) var globalKeyMonitor: Any? = nil
    private nonisolated(unsafe) var localKeyMonitor: Any? = nil

    // MARK: - Threshold Calibration
    @Published var isCalibrating: Bool = false
    @Published var calibrationPressure: Float = 0
    @Published var globalThreshold: Float = 150.0 {
        didSet { UserDefaults.standard.set(globalThreshold, forKey: "globalThreshold") }
    }

    private var activityToken: NSObjectProtocol?

    // MARK: - Kill Switch (⌥⌘ + Force Click 3s)
    private var forceClickStart: Date? = nil
    private var killSwitchModifiersHeld: Bool = false

    // MARK: - Custom Shortcut Creation
    @Published var isAddingShortcut: Bool = false
    @Published var newShortcutKey: String = ""
    @Published var newShortcutType: Int = 0  // 0 = app, 1 = text
    @Published var newShortcutText: String = ""
    @Published var selectedAppIndex: Int = 0
    @Published var installedApps: [InstalledAppInfo] = []
    
    @Published var availableMacShortcuts: [String] = []
    @Published var selectedMacShortcutIndex: Int = 0

    // MARK: - ForceCorners
    enum CornerType: String, CaseIterable, Identifiable, Codable {
        case topLeft = "Top Left"
        case topRight = "Top Right"
        case bottomLeft = "Bottom Left"
        case bottomRight = "Bottom Right"
        var id: String { rawValue }
    }

    struct CornerShortcut: Identifiable, Codable {
        let id: UUID
        var corner: CornerType
        var action: ShortcutAction
        var isEnabled: Bool = true

        init(corner: CornerType, action: ShortcutAction, isEnabled: Bool = true) {
            self.id = UUID()
            self.corner = corner
            self.action = action
            self.isEnabled = isEnabled
        }
    }

    @Published var cornerShortcuts: [CornerShortcut] = [] {
        didSet { saveCornerShortcuts() }
    }
    private var activeCornerTouches: [Int32: (startPos: CGPoint, corner: CornerType)] = [:]

    // MARK: - ForceGestures
    struct GestureShortcut: Identifiable, Codable {
        let id: UUID
        var template: StrokeTemplate
        var action: ShortcutAction
        var isEnabled: Bool = true

        init(template: StrokeTemplate, action: ShortcutAction, isEnabled: Bool = true) {
            self.id = UUID()
            self.template = template
            self.action = action
            self.isEnabled = isEnabled
        }
    }

    @Published var gestureShortcuts: [GestureShortcut] = [] {
        didSet { saveGestureShortcuts() }
    }
    @Published var currentStrokePoints: [StrokePoint] = []
    private var gestureTouchID: Int32? = nil
    @Published var gestureFeedback: String? = nil
    @Published var isAddingGestureShortcut: Bool = false
    @Published var recordedGesturePoints: [StrokePoint]? = nil
    @Published var newGestureName: String = ""
    @Published var newGestureType: Int = 0
    @Published var newGestureText: String = ""
    @Published var newGestureAppIndex: Int = 0

    // MARK: - Haptic Notifications
    struct HapticNotification: Identifiable, Codable {
        let id: UUID
        var appBundleIdentifier: String
        var appName: String
        var pattern: String
        var isEnabled: Bool = true

        init(appBundleIdentifier: String, appName: String, pattern: String, isEnabled: Bool = true) {
            self.id = UUID()
            self.appBundleIdentifier = appBundleIdentifier
            self.appName = appName
            self.pattern = pattern
            self.isEnabled = isEnabled
        }
    }
    
    @Published var hapticNotifications: [HapticNotification] = [] {
        didSet { saveHapticNotifications() }
    }
    @Published var isAddingHapticNotification: Bool = false
    @Published var newHapticAppIndex: Int = 0
    @Published var newHapticPattern: String = ""
    
    private var notificationObserver: AXObserver?

    // MARK: - Workflows
    @Published var workflows: [Workflow] = [] {
        didSet { saveWorkflows() }
    }
    @Published var isAddingWorkflow: Bool = false
    @Published var newWorkflowName: String = ""
    @Published var newWorkflowSteps: [WorkflowStep] = []
    @Published var newWorkflowTriggerType: WorkflowTriggerType = .forceKey
    @Published var newWorkflowTriggerValue: String = ""
    @Published var isRunningWorkflow: Bool = false
    @Published var workflowFeedback: String? = nil
    
    // MARK: - Adding a step to a workflow
    @Published var isAddingWorkflowStep: Bool = false
    @Published var newStepType: WorkflowStepType = .launchApp
    @Published var newStepValue: String = ""
    @Published var newStepAppIndex: Int = 0
    @Published var newStepShortcutIndex: Int = 0
    @Published var newStepDelaySeconds: String = "1"
    
    // MARK: - Native Shortcut Bindings
    @Published var nativeShortcutBindings: [NativeShortcutBinding] = [] {
        didSet { saveNativeShortcutBindings() }
    }
    @Published var isAssigningNativeShortcut: Bool = false
    @Published var selectedNativeShortcutIndex: Int = 0
    @Published var nativeBindingTriggerType: WorkflowTriggerType = .forceKey
    @Published var nativeBindingTriggerValue: String = ""

    // Single scalar — very cheap to publish, updates pressure display on all tabs
    // Single scalar — very cheap to publish, updates pressure display on all tabs
    @Published var isVisualisationActive: Bool = false {
        didSet { _internalVisualisationActive = isVisualisationActive }
    }
    @Published var currentPressure: Float = 0

    var currentPressureText: String {
        String(format: "%.0f", currentPressure)
    }

    var guidedLoadPressure: Float {
        max(0, objectPressure - baselinePressure)
    }

    var guidedLoadPressureText: String {
        String(format: "%.0f", guidedLoadPressure)
    }

    var baselinePressureText: String {
        String(format: "%.0f", baselinePressure)
    }

    var estimatedWeightText: String {
        estimatedWeightGrams < 10
            ? String(format: "%.1f g", estimatedWeightGrams)
            : String(format: "%.0f g", estimatedWeightGrams)
    }

    private let manager = OMSManager.shared
    private let guidedHoldDuration: TimeInterval = 3
    private let objectDetectionThreshold: Float = 1.0
    private let gramsPerPressureUnit: Float = 1.35
    private var task: Task<Void, Never>?
    private var safetyTimer: Timer?
    private var displayTimer: Timer?
    private var guidedPhaseStart: Date?
    private var baselineSamples = [Float]()
    private var objectSamples = [Float]()

    /// Suppresses didSet persistence during bulk-load at init
    private var _suppressPersistence = false

    init() {
        _suppressPersistence = true
        loadDevices()
        loadPersistedData()
        loadInstalledApps()
        loadMacShortcuts()
        checkPermissions()
        _suppressPersistence = false
    }

    // Internal state for full-speed shortcut/gesture processing
    // (not @Published — no SwiftUI cost)
    private var _internalTouchData = [OMSTouchData]()
    private var _internalStrokePoints: [StrokePoint] = []

    func onAppear() {
        setupNotificationObserver()
        // ── THE DISPLAY ENGINE: Decouples Raw Input from UI Rendering ──
        displayTimer = Timer.scheduledTimer(withTimeInterval: 1/60, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            // We use Task { @MainActor } to safely bridge from the timer to our UI properties
            Task { @MainActor in
                let pressure = self._internalLatestPressure
                let touches = self._internalLatestTouchData
                let tab = self._internalTabIndex
                
                self.currentPressure = pressure
                
                if self.isCalibrating {
                    self.calibrationPressure = self.currentPressure
                }
                
                if self.showExperimentalView {
                    self.touchData = touches
                    self.smoothedPressure = self.smoothingAlpha * self.currentPressure + (1 - self.smoothingAlpha) * self.smoothedPressure
                    if self.currentPressure > self.sessionPeakPressure { self.sessionPeakPressure = self.currentPressure }
                    self.forceHistory.append(self.currentPressure)
                    if self.forceHistory.count > self.maxForceHistoryCount {
                        self.forceHistory.removeFirst(self.forceHistory.count - self.maxForceHistoryCount)
                    }
                    self.updatePressurePaint(with: touches)
                } else {
                    switch tab {
                    case 3: // Gestures
                        self.currentStrokePoints = self._internalStrokePoints
                        
                    case 5: // Accurate
                        self.touchData = touches
                        self.smoothedPressure = self.smoothingAlpha * self.currentPressure + (1 - self.smoothingAlpha) * self.smoothedPressure
                        if self.currentPressure > self.sessionPeakPressure { self.sessionPeakPressure = self.currentPressure }
                        self.updateGuidedMeasurement()
                        
                    case 6: // Visualise
                        if self._internalVisualisationActive {
                            self.touchData = touches
                            self.smoothedPressure = self.smoothingAlpha * self.currentPressure + (1 - self.smoothingAlpha) * self.smoothedPressure
                            if self.currentPressure > self.sessionPeakPressure { self.sessionPeakPressure = self.currentPressure }
                            self.forceHistory.append(self.currentPressure)
                            if self.forceHistory.count > self.maxForceHistoryCount {
                                self.forceHistory.removeFirst(self.forceHistory.count - self.maxForceHistoryCount)
                            }
                            self.updatePressurePaint(with: touches)
                        } else if !self.touchData.isEmpty {
                            self.touchData = []
                        }
                    default:
                        if !self.touchData.isEmpty { self.touchData = [] }
                    }
                }
                
                if self.isAddingGestureShortcut {
                    self.currentStrokePoints = self._internalStrokePoints
                }
            }
        }

        task = Task { [weak self, manager] in
            for await touchData in manager.touchDataStream {
                guard let self = self else { return }
                
                // ── BACKGROUND ENGINE (RAW SPEED) ──
                let maxPressure = touchData.map(\.pressure).max() ?? 0
                self._internalLatestPressure = maxPressure
                self._internalLatestTouchData = touchData
                self._internalTouchData = touchData
                
                self.checkKillSwitch()
                self.processCornersAndGestures(touchData: touchData)
            }
        }

        if !isListening {
            start()
        }

        // Auto-start shortcut monitoring
        if !isMonitoringShortcuts {
            startShortcutMonitoring()
        }

        safetyTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateHapticStatus()
            }
        }
    }

    func onDisappear() {
        task?.cancel()
        displayTimer?.invalidate()
        displayTimer = nil
        safetyTimer?.invalidate()
        safetyTimer = nil
        stop()
        stopShortcutMonitoring()
        ensureHapticsSafe()
    }

    deinit {
        if !manager.isHapticEnabled {
            print("⚠️ Restoring haptics during ViewModel cleanup")
            manager.setHapticEnabled(true)
        }
    }

    func start() {
        if manager.startListening() {
            isListening = true
            statusMessage = "Listening for touches"
        } else if manager.isListening {
            isListening = true
            statusMessage = "Listening for touches"
        } else {
            statusMessage = "Could not start multitouch listener"
        }
    }

    func stop() {
        if manager.stopListening() {
            isListening = false
            touchData = []
            statusMessage = "Stopped"
        }
    }

    func loadDevices() {
        availableDevices = manager.availableDevices
        // Try to restore previously selected device
        if let savedDeviceID = UserDefaults.standard.string(forKey: "selectedDeviceID"),
           let savedDevice = availableDevices.first(where: { $0.deviceID == savedDeviceID }) {
            selectDevice(savedDevice)
        } else if let trackpad = preferredTrackpad(from: availableDevices) {
            selectDevice(trackpad)
        } else {
            selectedDevice = manager.currentDevice
            updateHapticStatus()
        }
    }

    func selectDevice(_ device: OMSDeviceInfo) {
        if manager.selectDevice(device) {
            selectedDevice = device
            UserDefaults.standard.set(device.deviceID, forKey: "selectedDeviceID")
            updateHapticStatus()
            statusMessage = "Selected \(device.deviceName)"
        } else {
            statusMessage = "Could not select \(device.deviceName)"
        }
    }

    private func preferredTrackpad(from devices: [OMSDeviceInfo]) -> OMSDeviceInfo? {
        devices.first { device in
            device.deviceName.localizedCaseInsensitiveContains("trackpad")
        } ?? devices.first { $0.isBuiltIn }
    }

    func startHaptics() {
        if manager.setHapticEnabled(true) {
            isHapticEnabled = true
            statusMessage = "Haptics enabled"
        } else {
            updateHapticStatus()
            statusMessage = "Could not enable haptics"
        }
    }

    func stopHaptics() {
        if manager.setHapticEnabled(false) {
            isHapticEnabled = false
            statusMessage = "Haptics disabled"
        } else {
            updateHapticStatus()
            statusMessage = "Could not disable haptics"
        }
    }

    func updateHapticStatus() {
        isHapticEnabled = manager.isHapticEnabled
    }

    func ensureHapticsSafe() {
        if !manager.isHapticEnabled {
            print("⚠️ Safety check: Restoring haptics to prevent trackpad issues")
            manager.setHapticEnabled(true)
            updateHapticStatus()
        }
    }

    // MARK: - Force History & Smoothing

    // Force history, smoothed pressure, and calibration pressure are now
    // updated inline in the onAppear event loop for proper throttling.

    func resetSessionPeak() {
        sessionPeakPressure = 0
    }

    // MARK: - Threshold Calibration

    func startCalibration() {
        isCalibrating = true
        calibrationPressure = 0
    }

    func confirmCalibration() {
        guard calibrationPressure > 0 else { return }
        globalThreshold = calibrationPressure
        // Update all shortcuts to use new threshold
        for i in shortcuts.indices {
            shortcuts[i].pressureThreshold = globalThreshold
        }
        isCalibrating = false
        shortcutFeedback = "Threshold set to \(String(format: "%.1f", globalThreshold))"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.shortcutFeedback = nil
        }
    }

    func cancelCalibration() {
        isCalibrating = false
    }

    // MARK: - Kill Switch

    private func checkKillSwitch() {
        let flags = NSEvent.modifierFlags
        let optionCmd = flags.contains(.option) && flags.contains(.command)

        if optionCmd && currentPressure > globalThreshold {
            if forceClickStart == nil {
                forceClickStart = Date()
            } else if let start = forceClickStart, Date().timeIntervalSince(start) >= 3.0 {
                // Kill switch triggered
                if isMonitoringShortcuts {
                    stopShortcutMonitoring()
                    shortcutFeedback = "Monitoring disabled via kill switch"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                        self?.shortcutFeedback = nil
                    }
                }
                forceClickStart = nil
            }
        } else {
            forceClickStart = nil
        }
    }

    // MARK: - Force Touch Shortcuts

    // MARK: - Persistence Keys
    private static let shortcutsKey = "savedShortcuts"
    private static let cornerShortcutsKey = "savedCornerShortcuts"
    private static let gestureShortcutsKey = "savedGestureShortcuts"
    private static let hapticNotificationsKey = "savedHapticNotifications"
    private static let workflowsKey = "savedWorkflows"
    private static let nativeShortcutBindingsKey = "savedNativeShortcutBindings"
    private static let globalThresholdKey = "globalThreshold"
    private static let selectedDeviceIDKey = "selectedDeviceID"

    func loadPersistedData() {
        let defaults = UserDefaults.standard

        // Load threshold (0 means never saved → use default)
        let savedThreshold = defaults.float(forKey: Self.globalThresholdKey)
        if savedThreshold > 0 {
            globalThreshold = savedThreshold
        }

        // Load shortcuts
        if let data = defaults.data(forKey: Self.shortcutsKey),
           let decoded = try? JSONDecoder().decode([ForceTouchShortcut].self, from: data) {
            shortcuts = decoded
        } else {
            shortcuts = Self.defaultShortcuts()
        }

        // Load corner shortcuts
        if let data = defaults.data(forKey: Self.cornerShortcutsKey),
           let decoded = try? JSONDecoder().decode([CornerShortcut].self, from: data) {
            cornerShortcuts = decoded
        } else {
            cornerShortcuts = Self.defaultCornerShortcuts()
        }

        // Load gesture shortcuts
        if let data = defaults.data(forKey: Self.gestureShortcutsKey),
           let decoded = try? JSONDecoder().decode([GestureShortcut].self, from: data) {
            gestureShortcuts = decoded
        } else {
            gestureShortcuts = Self.defaultGestureShortcuts()
        }

        // Load haptic notifications
        if let data = defaults.data(forKey: Self.hapticNotificationsKey),
           let decoded = try? JSONDecoder().decode([HapticNotification].self, from: data) {
            hapticNotifications = decoded
        } else {
            hapticNotifications = []
        }

        // Load workflows
        if let data = defaults.data(forKey: Self.workflowsKey),
           let decoded = try? JSONDecoder().decode([Workflow].self, from: data) {
            workflows = decoded
        } else {
            workflows = []
        }

        // Load native shortcut bindings
        if let data = defaults.data(forKey: Self.nativeShortcutBindingsKey),
           let decoded = try? JSONDecoder().decode([NativeShortcutBinding].self, from: data) {
            nativeShortcutBindings = decoded
        } else {
            nativeShortcutBindings = []
        }
    }

    // MARK: - Save Helpers

    private func saveShortcuts() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(shortcuts) {
            UserDefaults.standard.set(data, forKey: Self.shortcutsKey)
        }
    }

    private func saveCornerShortcuts() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(cornerShortcuts) {
            UserDefaults.standard.set(data, forKey: Self.cornerShortcutsKey)
        }
    }

    private func saveGestureShortcuts() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(gestureShortcuts) {
            UserDefaults.standard.set(data, forKey: Self.gestureShortcutsKey)
        }
    }

    private func saveHapticNotifications() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(hapticNotifications) {
            UserDefaults.standard.set(data, forKey: Self.hapticNotificationsKey)
        }
    }

    private func saveWorkflows() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(workflows) {
            UserDefaults.standard.set(data, forKey: Self.workflowsKey)
        }
    }

    private func saveNativeShortcutBindings() {
        guard !_suppressPersistence else { return }
        if let data = try? JSONEncoder().encode(nativeShortcutBindings) {
            UserDefaults.standard.set(data, forKey: Self.nativeShortcutBindingsKey)
        }
    }

    // MARK: - Default Data (first launch only)

    private static func defaultShortcuts() -> [ForceTouchShortcut] {
        [
            ForceTouchShortcut(keyCharacter: "M", appName: "Music", bundleIdentifier: "com.apple.Music", pressureThreshold: 150.0),
            ForceTouchShortcut(keyCharacter: "S", appName: "Safari", bundleIdentifier: "com.apple.Safari", pressureThreshold: 150.0),
            ForceTouchShortcut(keyCharacter: "N", appName: "Notes", bundleIdentifier: "com.apple.Notes", pressureThreshold: 150.0),
            ForceTouchShortcut(keyCharacter: "T", appName: "Terminal", bundleIdentifier: "com.apple.Terminal", pressureThreshold: 150.0),
            ForceTouchShortcut(keyCharacter: "C", appName: "Calculator", bundleIdentifier: "com.apple.calculator", pressureThreshold: 150.0),
        ]
    }

    private static func defaultCornerShortcuts() -> [CornerShortcut] {
        [
            CornerShortcut(corner: .topLeft, action: .launchApp(bundleIdentifier: "com.apple.Safari", appName: "Safari")),
            CornerShortcut(corner: .topRight, action: .launchApp(bundleIdentifier: "com.apple.Terminal", appName: "Terminal")),
            CornerShortcut(corner: .bottomLeft, action: .launchApp(bundleIdentifier: "com.apple.Notes", appName: "Notes")),
            CornerShortcut(corner: .bottomRight, action: .launchApp(bundleIdentifier: "com.apple.calculator", appName: "Calculator"))
        ]
    }

    private static func defaultGestureShortcuts() -> [GestureShortcut] {
        let vShapeTemplate = StrokeTemplate(name: "V", points: [
            StrokePoint(x: 30, y: 30), StrokePoint(x: 50, y: 70), StrokePoint(x: 70, y: 30)
        ])
        return [
            GestureShortcut(template: vShapeTemplate, action: .launchApp(bundleIdentifier: "com.apple.Music", appName: "Music"))
        ]
    }

    /// Legacy alias kept for compatibility
    func setupDefaultShortcuts() {
        loadPersistedData()
    }

    func startShortcutMonitoring() {
        guard globalKeyMonitor == nil else { return }

        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                self?.handleKeyEvent(event)
            }
        }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                self?.handleKeyEvent(event)
            }
            return event
        }

        isMonitoringShortcuts = true
        statusMessage = "Shortcut monitoring active"
        
        // Prevent App Nap while monitoring so background touches are processed
        if activityToken == nil {
            activityToken = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "Monitoring trackpad inputs in background")
        }
    }

    func stopShortcutMonitoring() {
        if let monitor = globalKeyMonitor {
            NSEvent.removeMonitor(monitor)
            globalKeyMonitor = nil
        }
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            localKeyMonitor = nil
        }
        isMonitoringShortcuts = false
        
        if let token = activityToken {
            ProcessInfo.processInfo.endActivity(token)
            activityToken = nil
        }
    }

    private func handleKeyEvent(_ event: NSEvent) {
        guard isMonitoringShortcuts else { return }
        guard let chars = event.characters?.uppercased() else { return }

        // Check simple force touch shortcuts first
        for shortcut in shortcuts where shortcut.isEnabled {
            if chars.contains(shortcut.keyCharacter.uppercased()) && currentPressure >= shortcut.pressureThreshold {
                executeShortcut(shortcut)
                return
            }
        }
        
        // Check workflows & native bindings with forceKey trigger
        if currentPressure >= globalThreshold {
            for char in chars {
                checkWorkflowTrigger(triggerType: .forceKey, triggerValue: String(char))
            }
        }
    }

    func executeShortcut(_ shortcut: ForceTouchShortcut) {
        executeShortcutAction(shortcut.action, appName: shortcut.appName)
    }

    func executeShortcutAction(_ action: ShortcutAction, appName: String? = nil) {
        switch action {
        case .launchApp(let bundleIdentifier, let actionAppName):
            launchApp(bundleIdentifier: bundleIdentifier, appName: actionAppName)
        case .pasteText(let text):
            pasteText(text, label: appName ?? "Text")
        case .runMacShortcut(let name):
            runMacShortcut(name: name)
        case .runAppleScript(let source):
            executeAppleScript(source)
        }
    }

    private func launchApp(bundleIdentifier: String, appName: String) {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config) { [weak self] _, error in
                Task { @MainActor in
                    if let error = error {
                        self?.shortcutFeedback = "Failed: \(error.localizedDescription)"
                    } else {
                        self?.shortcutFeedback = "Launched \(appName)"
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        self?.shortcutFeedback = nil
                    }
                }
            }
        } else {
            shortcutFeedback = "App not found: \(appName)"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                self?.shortcutFeedback = nil
            }
        }
    }

    private func pasteText(_ text: String, label: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        // Simulate Cmd+V
        let src = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: true) // V key
        keyDown?.flags = .maskCommand
        let keyUp = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: false)
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)

        shortcutFeedback = "Pasted text"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.shortcutFeedback = nil
        }
    }

    private func executeAppleScript(_ source: String) {
        // We use osascript via Process for more robust execution and error capturing
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]
        
        let errorPipe = Pipe()
        process.standardError = errorPipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let status = process.terminationStatus
            if status != 0 {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                if let errorString = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !errorString.isEmpty {
                    print("AppleScript Error (status \(status)): \(errorString)")
                    Task { @MainActor in
                        self.shortcutFeedback = "Script Error: \(errorString.prefix(40))..."
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                            if self.shortcutFeedback?.starts(with: "Script Error") == true {
                                self.shortcutFeedback = nil
                            }
                        }
                    }
                }
            } else {
                Task { @MainActor in
                    self.shortcutFeedback = "Executed Script"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        if self.shortcutFeedback == "Executed Script" {
                            self.shortcutFeedback = nil
                        }
                    }
                }
            }
        } catch {
            print("Failed to spawn osascript: \(error)")
        }
    }

    func runMacShortcut(name: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        task.arguments = ["run", name]
        do {
            try task.run()
            shortcutFeedback = "Ran Shortcut: \(name)"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                self?.shortcutFeedback = nil
            }
        } catch {
            shortcutFeedback = "Failed: \(error.localizedDescription)"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                self?.shortcutFeedback = nil
            }
        }
    }

    // MARK: - App Icon Helper

    func appIcon(for shortcut: ForceTouchShortcut) -> NSImage? {
        switch shortcut.action {
        case .launchApp(let bundleIdentifier, _):
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
                return NSWorkspace.shared.icon(forFile: url.path)
            }
            return nil
        case .pasteText:
            return NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Paste")
        case .runMacShortcut:
            return NSImage(systemSymbolName: "square.2.layers.3d.bottom.filled", accessibilityDescription: "Mac Shortcut")
        case .runAppleScript:
            return NSImage(systemSymbolName: "applescript.fill", accessibilityDescription: "AppleScript")
        }
    }

    func addShortcut(keyCharacter: String, action: ShortcutAction, threshold: Float) {
        let shortcut = ForceTouchShortcut(
            keyCharacter: keyCharacter,
            action: action,
            pressureThreshold: threshold
        )
        shortcuts.append(shortcut)
    }

    func removeShortcut(_ shortcut: ForceTouchShortcut) {
        shortcuts.removeAll { $0.id == shortcut.id }
    }

    func toggleShortcut(_ shortcut: ForceTouchShortcut) {
        if let index = shortcuts.firstIndex(where: { $0.id == shortcut.id }) {
            shortcuts[index].isEnabled.toggle()
        }
    }

    // MARK: - Installed Apps

    func loadInstalledApps() {
        var apps: [InstalledAppInfo] = []
        let appDirs = ["/Applications", "/System/Applications", "/System/Applications/Utilities"]
        for dir in appDirs {
            guard let contents = try? FileManager.default.contentsOfDirectory(atPath: dir) else { continue }
            for item in contents where item.hasSuffix(".app") {
                let fullPath = "\(dir)/\(item)"
                let url = URL(fileURLWithPath: fullPath)
                if let bundle = Bundle(url: url), let bid = bundle.bundleIdentifier {
                    let name = item.replacingOccurrences(of: ".app", with: "")
                    apps.append(InstalledAppInfo(name: name, bundleIdentifier: bid, url: url))
                }
            }
        }
        installedApps = apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func loadMacShortcuts() {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        task.arguments = ["list"]
        task.standardOutput = pipe
        do {
            try task.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8) {
                availableMacShortcuts = output.components(separatedBy: "\n").filter { !$0.isEmpty }
            }
        } catch {
            print("Failed to load shortcuts: \(error)")
        }
    }

    func confirmAddShortcut() {
        let key = newShortcutKey.uppercased()
        guard !key.isEmpty else { return }

        let action: ShortcutAction
        if newShortcutType == 0 {
            guard selectedAppIndex < installedApps.count else { return }
            let app = installedApps[selectedAppIndex]
            action = .launchApp(bundleIdentifier: app.bundleIdentifier, appName: app.name)
        } else if newShortcutType == 1 {
            guard !newShortcutText.isEmpty else { return }
            action = .pasteText(text: newShortcutText)
        } else if newShortcutType == 2 {
            guard selectedMacShortcutIndex < availableMacShortcuts.count else { return }
            action = .runMacShortcut(name: availableMacShortcuts[selectedMacShortcutIndex])
        } else {
            guard !newShortcutText.isEmpty else { return }
            action = .runAppleScript(source: newShortcutText)
        }

        addShortcut(keyCharacter: key, action: action, threshold: globalThreshold)
        isAddingShortcut = false
        newShortcutKey = ""
        newShortcutText = ""
    }

    // MARK: - Workflow Execution Engine

    func executeWorkflow(_ workflow: Workflow) {
        guard !isRunningWorkflow else { return }
        isRunningWorkflow = true
        workflowFeedback = "Running: \(workflow.name)..."
        
        Task {
            var lastAppID: String? = nil
            for (index, step) in workflow.steps.enumerated() {
                if Task.isCancelled { break }
                await MainActor.run {
                    workflowFeedback = "Step \(index + 1)/\(workflow.steps.count): \(step.displayLabel)"
                }
                
                if step.type == .launchApp {
                    lastAppID = step.value
                }
                
                await executeWorkflowStep(step, contextAppID: lastAppID)
            }
            await MainActor.run {
                workflowFeedback = "✓ Completed: \(workflow.name)"
                isRunningWorkflow = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                    if self?.workflowFeedback?.starts(with: "✓") == true {
                        self?.workflowFeedback = nil
                    }
                }
            }
        }
    }

    private func executeWorkflowStep(_ step: WorkflowStep, contextAppID: String? = nil) async {
        switch step.type {
        case .launchApp:
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: step.value) {
                    let config = NSWorkspace.OpenConfiguration()
                    config.activates = true
                    NSWorkspace.shared.openApplication(at: url, configuration: config) { _, _ in
                        continuation.resume()
                    }
                } else {
                    continuation.resume()
                }
            }
            // Small delay to let the app activate
            try? await Task.sleep(nanoseconds: 500_000_000)
            
        case .openURL:
            if step.value.contains("|") {
                let parts = step.value.components(separatedBy: "|")
                if parts.count == 2, let url = URL(string: parts[1]) {
                    let bundleId = parts[0]
                    _ = await MainActor.run {
                        if let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) {
                            NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
                        } else {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
            } else if let url = URL(string: step.value) {
                _ = await MainActor.run {
                    // Smart context: If we launched an app earlier in this workflow, try to open the URL in it
                    if let bundleId = contextAppID,
                       let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) {
                        NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
                    } else {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            
        case .runAppleScript:
            executeAppleScript(step.value)
            try? await Task.sleep(nanoseconds: 300_000_000)
            
        case .runMacShortcut:
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["run", step.value]
            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                print("Shortcut run error: \(error)")
            }
            
        case .pasteText:
            await MainActor.run {
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setString(step.value, forType: .string)
                let src = CGEventSource(stateID: .hidSystemState)
                let keyDown = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: true)
                keyDown?.flags = .maskCommand
                let keyUp = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: false)
                keyUp?.flags = .maskCommand
                keyDown?.post(tap: .cghidEventTap)
                keyUp?.post(tap: .cghidEventTap)
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
            
        case .delay:
            let seconds = Double(step.value) ?? 1.0
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        }
    }

    // MARK: - Workflow Management

    func addWorkflowStep() {
        let step: WorkflowStep
        switch newStepType {
        case .launchApp:
            guard newStepAppIndex < installedApps.count else { return }
            let app = installedApps[newStepAppIndex]
            step = WorkflowStep(type: .launchApp, value: app.bundleIdentifier, displayLabel: "Launch \(app.name)")
        case .openURL:
            guard !newStepValue.isEmpty else { return }
            step = WorkflowStep(type: .openURL, value: newStepValue, displayLabel: "Open \(newStepValue)")
        case .runAppleScript:
            guard !newStepValue.isEmpty else { return }
            let preview = String(newStepValue.prefix(30))
            step = WorkflowStep(type: .runAppleScript, value: newStepValue, displayLabel: "Script: \(preview)...")
        case .runMacShortcut:
            guard newStepShortcutIndex < availableMacShortcuts.count else { return }
            let name = availableMacShortcuts[newStepShortcutIndex]
            step = WorkflowStep(type: .runMacShortcut, value: name, displayLabel: "Shortcut: \(name)")
        case .pasteText:
            guard !newStepValue.isEmpty else { return }
            step = WorkflowStep(type: .pasteText, value: newStepValue, displayLabel: "Paste: \(String(newStepValue.prefix(20)))")
        case .delay:
            let secs = newStepDelaySeconds.isEmpty ? "1" : newStepDelaySeconds
            step = WorkflowStep(type: .delay, value: secs, displayLabel: "Wait \(secs)s")
        }
        newWorkflowSteps.append(step)
        isAddingWorkflowStep = false
        newStepValue = ""
    }

    func confirmAddWorkflow() {
        guard !newWorkflowName.isEmpty, !newWorkflowSteps.isEmpty, !newWorkflowTriggerValue.isEmpty else { return }
        let trigger = WorkflowTrigger(type: newWorkflowTriggerType, value: newWorkflowTriggerValue.uppercased())
        let workflow = Workflow(name: newWorkflowName, steps: newWorkflowSteps, trigger: trigger)
        workflows.append(workflow)
        
        // Reset creation state
        isAddingWorkflow = false
        newWorkflowName = ""
        newWorkflowSteps = []
        newWorkflowTriggerValue = ""
    }

    func removeWorkflow(_ workflow: Workflow) {
        workflows.removeAll { $0.id == workflow.id }
    }

    func toggleWorkflow(_ workflow: Workflow) {
        if let idx = workflows.firstIndex(where: { $0.id == workflow.id }) {
            workflows[idx].isEnabled.toggle()
        }
    }

    func removeWorkflowStep(at index: Int) {
        guard index < newWorkflowSteps.count else { return }
        newWorkflowSteps.remove(at: index)
    }

    // MARK: - Native Shortcut Binding Management

    func confirmAssignNativeShortcut() {
        guard selectedNativeShortcutIndex < availableMacShortcuts.count,
              !nativeBindingTriggerValue.isEmpty else { return }
        let name = availableMacShortcuts[selectedNativeShortcutIndex]
        let trigger = WorkflowTrigger(type: nativeBindingTriggerType, value: nativeBindingTriggerValue.uppercased())
        nativeShortcutBindings.append(NativeShortcutBinding(shortcutName: name, trigger: trigger))
        isAssigningNativeShortcut = false
        nativeBindingTriggerValue = ""
    }

    func removeNativeShortcutBinding(_ binding: NativeShortcutBinding) {
        nativeShortcutBindings.removeAll { $0.id == binding.id }
    }

    func toggleNativeShortcutBinding(_ binding: NativeShortcutBinding) {
        if let idx = nativeShortcutBindings.firstIndex(where: { $0.id == binding.id }) {
            nativeShortcutBindings[idx].isEnabled.toggle()
        }
    }

    func runNativeShortcutBinding(_ binding: NativeShortcutBinding) {
        runMacShortcut(name: binding.shortcutName)
    }

    // MARK: - Trigger Matching for Workflows & Native Bindings

    func checkWorkflowTrigger(triggerType: WorkflowTriggerType, triggerValue: String) {
        // Check workflows
        for workflow in workflows where workflow.isEnabled {
            if workflow.trigger.type == triggerType &&
               workflow.trigger.value.uppercased() == triggerValue.uppercased() {
                executeWorkflow(workflow)
                return
            }
        }
        // Check native shortcut bindings
        for binding in nativeShortcutBindings where binding.isEnabled {
            if binding.trigger.type == triggerType &&
               binding.trigger.value.uppercased() == triggerValue.uppercased() {
                runMacShortcut(name: binding.shortcutName)
                return
            }
        }
    }

    // MARK: - Guided Measurement

    func resetGuidedMeasurement() {
        guidedStep = .baseline
        guidedProgress = 0
        baselinePressure = 0
        objectPressure = 0
        comparisonEmoji = "scalemass"
        comparisonText = "Waiting for a stable measurement"
        estimatedWeightGrams = 0
        guidedPhaseStart = nil
        baselineSamples.removeAll()
        objectSamples.removeAll()
    }

    private func updateGuidedMeasurement() {
        switch guidedStep {
        case .baseline:
            updateBaselineMeasurement()
        case .placeObject:
            updateObjectDetection()
        case .stabilizing:
            updateObjectMeasurement()
        case .result:
            break
        }
    }

    private func updateBaselineMeasurement() {
        guard currentPressure > 0 else {
            guidedProgress = 0
            guidedPhaseStart = nil
            baselineSamples.removeAll()
            return
        }

        startGuidedPhaseIfNeeded()
        baselineSamples.append(currentPressure)
        updateGuidedProgress()

        if guidedProgress >= 1 {
            baselinePressure = average(baselineSamples)
            guidedStep = .placeObject
            guidedProgress = 0
            guidedPhaseStart = nil
            baselineSamples.removeAll()
        }
    }

    private func updateObjectDetection() {
        guard currentPressure > 0 else {
            resetGuidedMeasurement()
            return
        }

        let load = currentPressure - baselinePressure
        if load > objectDetectionThreshold {
            guidedStep = .stabilizing
            guidedProgress = 0
            guidedPhaseStart = Date()
            objectSamples = [currentPressure]
        }
    }

    private func updateObjectMeasurement() {
        guard currentPressure > 0 else {
            resetGuidedMeasurement()
            return
        }

        let load = currentPressure - baselinePressure
        guard load > 0 else {
            guidedStep = .placeObject
            guidedProgress = 0
            guidedPhaseStart = nil
            objectSamples.removeAll()
            return
        }

        objectSamples.append(currentPressure)
        updateGuidedProgress()

        if guidedProgress >= 1 {
            objectPressure = average(objectSamples)
            updateComparison(for: guidedLoadPressure)
            guidedStep = .result
            guidedProgress = 1
            guidedPhaseStart = nil
        }
    }

    private func startGuidedPhaseIfNeeded() {
        if guidedPhaseStart == nil {
            guidedPhaseStart = Date()
        }
    }

    private func updateGuidedProgress() {
        guard let guidedPhaseStart else { return }
        guidedProgress = min(1, Date().timeIntervalSince(guidedPhaseStart) / guidedHoldDuration)
    }

    private func average(_ values: [Float]) -> Float {
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Float(values.count)
    }

    private func updateComparison(for load: Float) {
        estimatedWeightGrams = max(0, load * gramsPerPressureUnit)

        switch estimatedWeightGrams {
        case ..<2:
            comparisonEmoji = "feather"
            comparisonText = "About a tiny peanut."
        case ..<8:
            comparisonEmoji = "pencil"
            comparisonText = "About a light pen cap or small coin."
        case ..<25:
            comparisonEmoji = "key.fill"
            comparisonText = "About a set of keys."
        case ..<70:
            comparisonEmoji = "drop.fill"
            comparisonText = "About a small sanitizer bottle."
        case ..<130:
            comparisonEmoji = "circle.fill"
            comparisonText = "About one ripe orange."
        case ..<250:
            comparisonEmoji = "cup.and.saucer.fill"
            comparisonText = "About a light cup or small jar."
        default:
            comparisonEmoji = "books.vertical.fill"
            comparisonText = "Heavier than the tiny-object range; handle this estimate carefully."
        }
    }

    // MARK: - Force Visualisation

    func clearPressurePaint() {
        pressurePaintSamples.removeAll()
    }

    private func updatePressurePaint(with touchData: [OMSTouchData]) {
        guard visualisationMode != .fabric else { return }
        let now = ProcessInfo.processInfo.systemUptime
        
        var newSamples = [PressurePaintSample]()
        for touch in touchData {
            guard touch.pressure > 0 else { continue }
            let count = Int(touch.pressure / 8) + 1
            let sampleCount = count > 7 ? 7 : (count < 1 ? 1 : count)
            
            for _ in 0..<sampleCount {
                let jitter = min(0.04, Double(touch.pressure) / 1800)
                let x = min(1.0, max(0.0, Double(touch.position.x) + Double.random(in: -jitter...jitter)))
                let y = min(1.0, max(0.0, Double(touch.position.y) + Double.random(in: -jitter...jitter)))
                let normalizedP = min(1.0, Double(touch.pressure) / 50.0)
                let hue = 0.52 + normalizedP * 0.20 + Double.random(in: -0.03...0.03)
                
                newSamples.append(PressurePaintSample(
                    x: x, y: y, pressure: touch.pressure,
                    radiusSeed: Double.random(in: 0.65...1.35),
                    hue: hue, age: now
                ))
            }
        }

        if !newSamples.isEmpty {
            pressurePaintSamples.append(contentsOf: newSamples)
            if pressurePaintSamples.count > 400 {
                pressurePaintSamples.removeFirst(pressurePaintSamples.count - 400)
            }
        }
    }

    // MARK: - Force Corners & Gestures Logic

    private func processCornersAndGestures(touchData: [OMSTouchData]) {
        let flags = NSEvent.modifierFlags
        let hasCommand = flags.contains(.command)
        let hasOption = flags.contains(.option)
        
        // 1. Force Gestures (Option + Command)
        if hasCommand && hasOption {
            if let touch = touchData.first {
                if gestureTouchID == nil || gestureTouchID == touch.id {
                    gestureTouchID = touch.id
                    _internalStrokePoints.append(StrokePoint(x: Double(touch.position.x), y: Double(touch.position.y)))
                }
            } else if gestureTouchID != nil {
                if isAddingGestureShortcut {
                    if _internalStrokePoints.count > 10 {
                        recordedGesturePoints = _internalStrokePoints
                    }
                } else {
                    processFinishedGesture()
                }
                gestureTouchID = nil
                _internalStrokePoints.removeAll()
            }
            activeCornerTouches.removeAll()
            return
        } else {
            if gestureTouchID != nil {
                gestureTouchID = nil
                _internalStrokePoints.removeAll()
            }
        }
        
        // 2. Force Corners (Command only)
        if hasCommand && !hasOption {
            var currentTouchIDs = Set<Int32>()
            
            for touch in touchData {
                currentTouchIDs.insert(touch.id)
                let x = CGFloat(touch.position.x)
                let y = CGFloat(touch.position.y) // OMS Y: 0 is bottom, 1 is top
                
                if let activeTouch = activeCornerTouches[touch.id] {
                    let start = activeTouch.startPos
                    let dist = hypot(x - start.x, y - start.y)
                    
                    if dist > 0.15 {
                        triggerCornerShortcut(corner: activeTouch.corner)
                        activeCornerTouches[touch.id] = nil
                    }
                } else {
                    if let corner = detectCorner(x: x, y: y) {
                        activeCornerTouches[touch.id] = (CGPoint(x: x, y: y), corner)
                    }
                }
            }
            
            for id in activeCornerTouches.keys {
                if !currentTouchIDs.contains(id) {
                    activeCornerTouches.removeValue(forKey: id)
                }
            }
        } else {
            activeCornerTouches.removeAll()
        }
    }
    
    private func detectCorner(x: CGFloat, y: CGFloat) -> CornerType? {
        let threshold: CGFloat = 0.15
        if x < threshold && y > 1.0 - threshold { return .topLeft }
        if x > 1.0 - threshold && y > 1.0 - threshold { return .topRight }
        if x < threshold && y < threshold { return .bottomLeft }
        if x > 1.0 - threshold && y < threshold { return .bottomRight }
        return nil
    }
    
    private func triggerCornerShortcut(corner: CornerType) {
        // Check simple corner shortcuts first
        if let shortcut = cornerShortcuts.first(where: { $0.corner == corner && $0.isEnabled }) {
            Task { @MainActor in
                executeShortcutAction(shortcut.action)
                shortcutFeedback = "Corner Swipe: \(corner.rawValue)"
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                    if self?.shortcutFeedback?.starts(with: "Corner") == true {
                        self?.shortcutFeedback = nil
                    }
                }
            }
            return
        }
        
        // Check workflows & native bindings with corner trigger
        let cornerValue: String
        switch corner {
        case .topLeft: cornerValue = "TOPLEFT"
        case .topRight: cornerValue = "TOPRIGHT"
        case .bottomLeft: cornerValue = "BOTTOMLEFT"
        case .bottomRight: cornerValue = "BOTTOMRIGHT"
        }
        checkWorkflowTrigger(triggerType: .corner, triggerValue: cornerValue)
    }
    
    private func processFinishedGesture() {
        guard _internalStrokePoints.count > 10 else { return }
        let templates = gestureShortcuts.filter { $0.isEnabled }.map { $0.template }
        guard let result = UnistrokeRecognizer.recognize(points: _internalStrokePoints, templates: templates) else { return }
        
        let (matchedTemplate, score) = result
        if score > 0.70 { // Tolerance threshold
            if let shortcut = gestureShortcuts.first(where: { $0.template.id == matchedTemplate.id }) {
                Task { @MainActor in
                    executeShortcutAction(shortcut.action)
                    gestureFeedback = "Drawn: \(matchedTemplate.name)"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                        self?.gestureFeedback = nil
                    }
                }
            }
        }
    }

    func confirmAddGesture() {
        guard let points = recordedGesturePoints, !newGestureName.isEmpty else { return }
        
        let action: ShortcutAction
        if newGestureType == 0 {
            guard newGestureAppIndex < installedApps.count else { return }
            let app = installedApps[newGestureAppIndex]
            action = .launchApp(bundleIdentifier: app.bundleIdentifier, appName: app.name)
        } else if newGestureType == 1 {
            guard !newGestureText.isEmpty else { return }
            action = .pasteText(text: newGestureText)
        } else {
            // Re-using newGestureAppIndex or another state for Mac Shortcuts if gestures support it,
            // but for now let's just assume we might need a dedicated index.
            // If newGestureType == 2, we should use a Mac Shortcut.
            // To be safe and since gesture doesn't have it yet, we just default to paste text if not implemented.
            guard !availableMacShortcuts.isEmpty else { return }
            action = .runMacShortcut(name: availableMacShortcuts[0]) 
            // Note: need to add proper UI for Gestures Mac Shortcut too!
        }
        
        let template = StrokeTemplate(name: newGestureName, points: points)
        gestureShortcuts.append(GestureShortcut(template: template, action: action))
        isAddingGestureShortcut = false
        recordedGesturePoints = nil
        newGestureName = ""
        newGestureText = ""
    }

    // MARK: - Haptic Testing Functions

    private var lastHapticTime: Date = Date.distantPast
    private let hapticDebounceInterval: TimeInterval = 0.010

    // MARK: - Haptic Notification Intercept

    func setupNotificationObserver() {
        let options = ["AXTrustedCheckOptionPrompt": true]
        guard AXIsProcessTrustedWithOptions(options as CFDictionary) else {
            print("⚠️ Accessibility permissions not granted. Cannot intercept notifications.")
            return
        }
        
        let workspace = NSWorkspace.shared
        guard let ncApp = workspace.runningApplications.first(where: { $0.bundleIdentifier == "com.apple.notificationcenterui" }) else { return }
        
        let pid = ncApp.processIdentifier
        var observer: AXObserver?
        let result = AXObserverCreate(pid, { observer, element, notification, refcon in
            guard let refcon = refcon else { return }
            let vm = Unmanaged<ContentViewModel>.fromOpaque(refcon).takeUnretainedValue()
            Task { @MainActor in
                vm.handleNotificationWindowCreated(element)
            }
        }, &observer)
        
        if result == .success, let observer = observer {
            let axApp = AXUIElementCreateApplication(pid)
            let refcon = Unmanaged.passUnretained(self).toOpaque()
            AXObserverAddNotification(observer, axApp, kAXCreatedNotification as CFString, refcon)
            AXObserverAddNotification(observer, axApp, kAXLayoutChangedNotification as CFString, refcon)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), AXObserverGetRunLoopSource(observer), .defaultMode)
            self.notificationObserver = observer
        }
    }
    
    private var lastHapticTexts: [Int: Date] = [:]
    private var currentHapticTask: Task<Void, Never>?

    private func handleNotificationWindowCreated(_ element: AXUIElement) {
        let combinedText = extractAllText(from: element)
        let textHash = combinedText.hashValue
        guard !combinedText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        let now = Date()
        
        // Clean up old hashes occasionally to prevent memory leak
        if lastHapticTexts.count > 100 {
            lastHapticTexts = lastHapticTexts.filter { now.timeIntervalSince($0.value) < 60.0 }
        }

        if let lastTime = lastHapticTexts[textHash], now.timeIntervalSince(lastTime) < 60.0 {
            // We already played a haptic for this exact notification text recently. Ignore.
            return
        }

        for notif in hapticNotifications where notif.isEnabled {
            if combinedText.localizedCaseInsensitiveContains(notif.appName) {
                lastHapticTexts[textHash] = now
                
                playHapticPattern(notif.pattern)
                shortcutFeedback = "Haptic: \(notif.appName)"
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                    if self?.shortcutFeedback?.starts(with: "Haptic") == true {
                        self?.shortcutFeedback = nil
                    }
                }
                break
            }
        }
    }
    
    private func extractAllText(from element: AXUIElement, depth: Int = 0) -> String {
        guard depth < 5 else { return "" } // Prevent infinite recursion
        
        var text = ""
        
        var titleValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &titleValue) == .success, let title = titleValue as? String {
            text += title + " "
        }
        
        var descValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &descValue) == .success, let desc = descValue as? String {
            text += desc + " "
        }
        
        var valueValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &valueValue) == .success, let val = valueValue as? String {
            text += val + " "
        }
        
        var childrenValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &childrenValue) == .success,
           let children = childrenValue as? [AXUIElement] {
            for child in children {
                text += extractAllText(from: child, depth: depth + 1)
            }
        }
        
        return text
    }
    
    func playHapticPattern(_ pattern: String) {
        currentHapticTask?.cancel()
        currentHapticTask = Task {
            for char in pattern {
                if Task.isCancelled { break }
                if char == "1" {
                    manager.triggerRawHaptic(actuationID: 6, unknown1: 0, unknown2: 1.0, unknown3: 2.0)
                } else if char == "2" {
                    manager.triggerRawHaptic(actuationID: 1, unknown1: 0, unknown2: 1.0, unknown3: 2.0)
                } else if char == "3" {
                    manager.triggerRawHaptic(actuationID: 2, unknown1: 0, unknown2: 1.0, unknown3: 2.0)
                } else if char == " " {
                    try? await Task.sleep(nanoseconds: 150_000_000)
                    continue
                }
                try? await Task.sleep(nanoseconds: 150_000_000)
            }
        }
    }
    
    func confirmAddHapticNotification() {
        guard newHapticAppIndex < installedApps.count, !newHapticPattern.isEmpty else { return }
        let app = installedApps[newHapticAppIndex]
        hapticNotifications.append(HapticNotification(appBundleIdentifier: app.bundleIdentifier, appName: app.name, pattern: newHapticPattern))
        isAddingHapticNotification = false
        newHapticPattern = ""
        saveHapticNotifications()
    }
    
    func removeHapticNotification(_ notification: HapticNotification) {
        hapticNotifications.removeAll(where: { $0.id == notification.id })
        saveHapticNotifications()
    }

    // MARK: - Raw Haptic Testing Properties
    @Published var customActuationID: String = "6"
    @Published var customUnknown1: String = "0"
    @Published var customUnknown2: String = "1.0"
    @Published var customUnknown3: String = "2.0"

    private func shouldTriggerHaptic() -> Bool {
        let now = Date()
        guard now.timeIntervalSince(lastHapticTime) >= hapticDebounceInterval else {
            print("🚫 Haptic debounced - too soon since last trigger")
            return false
        }
        lastHapticTime = now
        return true
    }

    func triggerRawHaptic() {
        guard shouldTriggerHaptic() else { return }

        guard let actuationID = Int32(customActuationID),
              let unknown1 = UInt32(customUnknown1),
              let unknown2 = Float(customUnknown2),
              let unknown3 = Float(customUnknown3) else {
            print("❌ Invalid haptic parameters")
            return
        }

        print("🎯 Raw Haptic - ID: \(actuationID), Unknown1: \(unknown1), Unknown2: \(unknown2), Unknown3: \(unknown3)")

        let result = manager.triggerRawHaptic(
            actuationID: actuationID,
            unknown1: unknown1,
            unknown2: unknown2,
            unknown3: unknown3
        )

        print("🎯 Raw haptic result: \(result)")
    }

    // MARK: - Gemini AI Integration

    func processAIRequest(_ userPrompt: String) async -> String {
        isThinkingAI = true
        let apiKey = "AIzaSyCH-JjiOYBVd15hQ5oftpsbfM_Ye4jappM"
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent?key=\(apiKey)")!
        
        let appList = installedApps.map { "\($0.name) (\($0.bundleIdentifier))" }.joined(separator: ", ")
        let shortcutList = availableMacShortcuts.joined(separator: ", ")
        
        let systemPrompt = """
        You are an AI assistant for TrackForce, a macOS app that creates Force Touch shortcuts and workflows.
        Your task is to parse the user's request and return a JSON object describing what to create.
        
        You can create TWO types of responses:
        
        ## Type 1: Simple Shortcut (single action)
        {
          "type": "shortcut",
          "triggerType": "corner" | "key",
          "triggerValue": "topLeft" | "topRight" | "bottomLeft" | "bottomRight" | "A" | "B" ... ,
          "actionType": "launchApp" | "pasteText" | "runMacShortcut" | "runAppleScript",
          "actionValue": "bundleID" | "text" | "shortcutName" | "AppleScript source",
          "explanation": "Friendly message explaining what you did"
        }
        
        ## Type 2: Workflow (multi-step complex command)
        Use this when the user wants MULTIPLE things to happen in sequence.
        {
          "type": "workflow",
          "name": "Descriptive name for the workflow",
          "triggerType": "corner" | "key",
          "triggerValue": "topLeft" | "topRight" | "bottomLeft" | "bottomRight" | "A" | "B" ... ,
          "steps": [
            { "stepType": "launchApp", "value": "bundleID", "label": "Launch Safari" },
            { "stepType": "delay", "value": "2", "label": "Wait 2s" },
            { "stepType": "openURL", "value": "https://docs.google.com/document/create", "label": "Open new Google Doc" },
            { "stepType": "runAppleScript", "value": "tell application \"Clock\" to activate", "label": "Open Clock" },
            { "stepType": "runMacShortcut", "value": "My Shortcut Name", "label": "Run My Shortcut" },
            { "stepType": "pasteText", "value": "Hello World", "label": "Paste greeting" }
          ],
          "explanation": "Friendly message explaining the workflow"
        }
        
        Step types: launchApp (bundleID), openURL (URL), runAppleScript (source), runMacShortcut (name), pasteText (text), delay (seconds).
        
        ## AppleScript Guidelines:
        - For system actions (closing windows, hiding apps, system settings), ALWAYS use AppleScript.
        - ALWAYS wrap system interactions in 'tell application \"System Events\"' blocks.
        - ALWAYS use 'try' blocks for potentially failing actions.
        - Example 'Close all windows':
          "tell application \"System Events\"\n  repeat with theProc in (every process whose background only is false)\n    try\n      tell theProc to close every window\n    end try\n  end repeat\nend tell"
        
        Available Triggers:
        - Corners: topLeft, topRight, bottomLeft, bottomRight (activated by ⌘ + corner swipe)
        - Keys: Any single uppercase letter A-Z (activated by Force Touch + key press)
        
        Context:
        - Installed Apps: [\(appList)]
        - Native Shortcuts: [\(shortcutList)]
        
        Return ONLY valid JSON. Use "workflow" for complex sequences, "shortcut" for single actions.
        If the request is ambiguous, pick the best match.
        """
        
        var historyContents: [[String: Any]] = []
        // Add recent history (skip first welcome message)
        for msg in aiChatHistory.dropFirst().suffix(6) {
            historyContents.append([
                "role": msg.isUser ? "user" : "model",
                "parts": [["text": msg.text]]
            ])
        }
        // Add current user prompt
        historyContents.append([
            "role": "user",
            "parts": [["text": userPrompt]]
        ])
        
        let requestBody: [String: Any] = [
            "system_instruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": historyContents,
            "generationConfig": [
                "responseMimeType": "application/json"
            ]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let httpResponse = response as? HTTPURLResponse
            
            isThinkingAI = false
            
            if let decoded = try? JSONDecoder().decode(GeminiResponse.self, from: data),
               let text = decoded.candidates.first?.content.parts.first?.text {
                
                // Clean the response
                let cleanedText = text.replacingOccurrences(of: "```json", with: "")
                                      .replacingOccurrences(of: "```", with: "")
                                      .trimmingCharacters(in: .whitespacesAndNewlines)
                
                if let jsonData = cleanedText.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                    
                    let explanation = json["explanation"] as? String ?? "Done!"
                    
                    // Apply the shortcut or workflow
                    await MainActor.run {
                        applyAIResult(json)
                    }
                    
                    return explanation
                }
                return "Failed to parse JSON: \n\n\(cleanedText)"
            }
            
            if let rawString = String(data: data, encoding: .utf8) {
                return "API Error (\(httpResponse?.statusCode ?? 0)):\n\(rawString)"
            }
        } catch {
            isThinkingAI = false
            return "Network Error: \(error.localizedDescription)"
        }
        isThinkingAI = false
        return "Sorry, I couldn't process that request."
    }
    
    private func applyAIResult(_ json: [String: Any]) {
        let responseType = json["type"] as? String ?? "shortcut"
        
        if responseType == "workflow" {
            applyAIWorkflow(json)
        } else {
            applyAIShortcut(json)
        }
    }
    
    private func applyAIWorkflow(_ json: [String: Any]) {
        guard let name = json["name"] as? String,
              let stepsArray = json["steps"] as? [[String: Any]],
              let triggerType = json["triggerType"] as? String,
              let triggerValue = json["triggerValue"] as? String else { return }
        
        var steps: [WorkflowStep] = []
        for stepJson in stepsArray {
            guard let stepTypeStr = stepJson["stepType"] as? String,
                  let value = stepJson["value"] as? String,
                  let label = stepJson["label"] as? String else { continue }
            
            let stepType: WorkflowStepType
            switch stepTypeStr {
            case "launchApp": stepType = .launchApp
            case "openURL": stepType = .openURL
            case "runAppleScript": stepType = .runAppleScript
            case "runMacShortcut": stepType = .runMacShortcut
            case "pasteText": stepType = .pasteText
            case "delay": stepType = .delay
            default: continue
            }
            steps.append(WorkflowStep(type: stepType, value: value, displayLabel: label))
        }
        
        guard !steps.isEmpty else { return }
        
        let wfTriggerType: WorkflowTriggerType = triggerType == "corner" ? .corner : .forceKey
        let trigger = WorkflowTrigger(type: wfTriggerType, value: triggerValue.uppercased())
        let workflow = Workflow(name: name, steps: steps, trigger: trigger)
        workflows.append(workflow)
        
        lastAIWorkflowID = workflow.id
        lastAIAppliedShortcut = "Workflow: \(name) (\(steps.count) steps)"
    }
    
    private func applyAIShortcut(_ json: [String: Any]) {
        guard let triggerType = json["triggerType"] as? String,
              let triggerValue = json["triggerValue"] as? String,
              let actionType = json["actionType"] as? String,
              let actionValue = json["actionValue"] as? String else { return }
        
        let action: ShortcutAction
        var actionLabel = ""
        switch actionType {
        case "launchApp":
            let appName = installedApps.first(where: { $0.bundleIdentifier == actionValue })?.name ?? actionValue
            action = .launchApp(bundleIdentifier: actionValue, appName: appName)
            actionLabel = appName
        case "pasteText":
            action = .pasteText(text: actionValue)
            actionLabel = "Paste: \(actionValue.prefix(15))..."
        case "runMacShortcut":
            action = .runMacShortcut(name: actionValue)
            actionLabel = "Shortcut: \(actionValue)"
        case "runAppleScript":
            action = .runAppleScript(source: actionValue)
            actionLabel = "Script: \(actionValue.prefix(15))..."
        default:
            return
        }
        
        var triggerLabel = ""
        if triggerType == "corner" {
            let corner: CornerType? = {
                switch triggerValue {
                case "topLeft": triggerLabel = "Top Left Corner"; return .topLeft
                case "topRight": triggerLabel = "Top Right Corner"; return .topRight
                case "bottomLeft": triggerLabel = "Bottom Left Corner"; return .bottomLeft
                case "bottomRight": triggerLabel = "Bottom Right Corner"; return .bottomRight
                default: return nil
                }
            }()
            
            if let corner = corner {
                if let idx = cornerShortcuts.firstIndex(where: { $0.corner == corner }) {
                    cornerShortcuts[idx].action = action
                } else {
                    cornerShortcuts.append(CornerShortcut(corner: corner, action: action))
                }
                lastAIAppliedShortcut = "\(triggerLabel) → \(actionLabel)"
            }
        } else if triggerType == "key" {
            let key = triggerValue.uppercased()
            if key.count == 1 {
                if let idx = shortcuts.firstIndex(where: { $0.keyCharacter == key }) {
                    shortcuts[idx].action = action
                } else {
                    addShortcut(keyCharacter: key, action: action, threshold: globalThreshold)
                }
                lastAIAppliedShortcut = "Key [\(key)] → \(actionLabel)"
            }
        }
    }

}

struct AIChatMessage: Identifiable, Codable {
    let id: UUID
    let text: String
    let isUser: Bool
    let timestamp: Date
    
    init(text: String, isUser: Bool) {
        self.id = UUID()
        self.text = text
        self.isUser = isUser
        self.timestamp = Date()
    }
}

// MARK: - Gemini Response Models

struct GeminiResponse: Codable {
    struct Candidate: Codable {
        struct Content: Codable {
            struct Part: Codable {
                let text: String
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}
