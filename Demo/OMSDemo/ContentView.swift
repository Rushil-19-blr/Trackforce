//
//  ContentView.swift
//  OMSDemo
//
//  Created by Takuto Nakamura on 2024/03/02.
//

import OpenMultitouchSupport
import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: ContentViewModel
    @State private var showAbout = false

    init(viewModel: ContentViewModel = ContentViewModel()) {
        self.viewModel = viewModel
    }

    var body: some View {
        ZStack {
            if !viewModel.hasCompletedOnboarding {
                OnboardingView(viewModel: viewModel)
                    .transition(.opacity.animation(.easeInOut(duration: 0.3)))
            } else if viewModel.showExperimentalView {
                experimentalTabView
                    .transition(.opacity.animation(.easeInOut(duration: 0.2)))
            } else {
                mainTabView
                    .transition(.opacity.animation(.easeInOut(duration: 0.2)))
            }
        }
        .frame(width: currentContentSize.0, height: currentContentSize.1)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentContentSize.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentContentSize.1)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.hasCompletedOnboarding)
        .onAppear { viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            viewModel.ensureHapticsSafe()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willHideNotification)) { _ in
            viewModel.ensureHapticsSafe()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            viewModel.ensureHapticsSafe()
        }
    }

    // MARK: - Content size per tab
    private var currentContentSize: (CGFloat, CGFloat) {
        if !viewModel.hasCompletedOnboarding { return (520, 480) }
        if viewModel.showExperimentalView { return (680, 720) }
        switch viewModel.selectedMainTab {
        case 0: return (760, 740)   // Home Screen — large grid
        case 1: return (580, 640)   // Shortcuts
        case 2: return (580, 640)   // ForceCorners
        case 3: return (580, 780)   // ForceGestures
        case 4: return (580, 640)   // Haptics
        case 5: return (640, 720)   // Accurate
        case 6: return (720, 860)   // Visualise
        case 7: return (580, 700)   // Workflows
        case 8: return (580, 700)   // Native Shortcuts
        case 9: return (580, 700)   // AI Assistant
        default: return (580, 640)
        }
    }

    private var mainTabView: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                TabView(selection: $viewModel.selectedMainTab) {
                    HomeView(viewModel: viewModel)
                        .frame(width: 760, height: 700)
                        .tabItem { Label("Home", systemImage: "house.fill") }
                        .tag(0)

                    ShortcutsView(viewModel: viewModel)
                        .frame(width: 580, height: 600)
                        .tabItem { Label("Shortcuts", systemImage: "command.circle.fill") }
                        .tag(1)

                    ForceCornersView(viewModel: viewModel)
                        .frame(width: 580, height: 600)
                        .tabItem { Label("Corners", systemImage: "rectangle.inset.topleft.filled") }
                        .tag(2)

                    ForceDrawView(viewModel: viewModel)
                        .frame(width: 580, height: 760)
                        .tabItem { Label("Gestures", systemImage: "scribble.variable") }
                        .tag(3)

                    HapticNotificationsView(viewModel: viewModel)
                        .frame(width: 580, height: 600)
                        .tabItem { Label("Haptics", systemImage: "bell.and.waves.left.and.right.fill") }
                        .tag(4)

                    Group {
                        if viewModel.selectedMainTab == 5 {
                            guidedPressureView
                        } else {
                            Color.clear
                        }
                    }
                    .frame(width: 640, height: 680)
                    .tabItem { Label("Accurate", systemImage: "scalemass.fill") }
                    .tag(5)

                    Group {
                        if viewModel.selectedMainTab == 6 {
                            forceVisualiseView
                        } else {
                            Color.clear
                        }
                    }
                    .frame(width: 720, height: 820)
                    .tabItem { Label("Visualise", systemImage: "waveform.path.ecg") }
                    .tag(6)

                    WorkflowsView(viewModel: viewModel)
                        .frame(width: 580, height: 660)
                        .tabItem { Label("Workflows", systemImage: "rectangle.stack.fill") }
                        .tag(7)

                    NativeShortcutsView(viewModel: viewModel)
                        .frame(width: 580, height: 660)
                        .tabItem { Label("Shortcuts App", systemImage: "square.2.layers.3d.bottom.filled") }
                        .tag(8)

                    TrackForceAIView(viewModel: viewModel)
                        .frame(width: 580, height: 660)
                        .tabItem { Label("Shortcuts Assistant", systemImage: "sparkles") }
                        .tag(9)
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.selectedMainTab)

                if viewModel.selectedMainTab != 9 {
                    globalFooter
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            
            // Floating Home Button (visible when not on Home Screen)
            if viewModel.selectedMainTab != 0 {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        viewModel.selectedMainTab = 0
                    }
                } label: {
                    Image(systemName: "house.fill")
                        .font(.system(size: 14, weight: .bold))
                        .frame(width: 36, height: 36)
                        .liquidGlassCapsule()
                }
                .buttonStyle(.plain)
                .padding(20)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
    }

    private var globalFooter: some View {
        HStack(spacing: 0) {
            // Left Side: Settings & About
            HStack(spacing: 12) {
                Button { viewModel.showExperimentalView = true } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                        .liquidGlassCapsule()
                }
                .buttonStyle(.plain)
                
                Button(action: { showAbout = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 11))
                        Text("About")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .frame(height: 36)
                    .padding(.horizontal, 14)
                    .contentShape(Rectangle())
                    .liquidGlassCapsule()
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 20)
            
            Spacer()
            
            // Center: Status & Launch at Login
            HStack(spacing: 24) {
                HStack(spacing: 8) {
                    Toggle("", isOn: $viewModel.isLaunchAtLoginEnabled)
                        .toggleStyle(.switch)
                        .scaleEffect(0.7)
                        .labelsHidden()
                    Text("Launch at Login")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                monitoringStatus
            }
            
            Spacer()
            
            // Right Side: Version
            Text("v1.3.4")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary.opacity(0.5))
                .frame(width: 100, alignment: .trailing)
                .padding(.trailing, 20)
        }
    }

    private var monitoringStatus: some View {
        HStack(spacing: 8) {
            Image(systemName: viewModel.isMonitoringShortcuts ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(viewModel.isMonitoringShortcuts ? .green : .red.opacity(0.7))
            Circle()
                .fill(viewModel.isMonitoringShortcuts ? Color.green : Color.red.opacity(0.6))
                .frame(width: 6, height: 6)
            Text(viewModel.isMonitoringShortcuts ? "Active" : "Paused")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .contentShape(Rectangle())
        .liquidGlassCapsule()
    }

    private var experimentalTabView: some View {
        ZStack {
            TabView {
                visualDemoView.tabItem { Label("Demo", systemImage: "hand.tap.fill") }
                rawPressureView.tabItem { Label("Raw", systemImage: "number") }
            }
            VStack { Spacer(); HStack { backButton; Spacer() } }.padding(16)
        }
        .frame(width: 680, height: 720)
    }

    private var backButton: some View {
        Button { viewModel.showExperimentalView = false } label: {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                Text("Back")
            }.font(.system(size: 14, weight: .medium, design: .rounded))
                .frame(height: 34).padding(.horizontal, 12)
        }
        .buttonStyle(.plain)
        .liquidGlassRounded(cornerRadius: 10)
    }

    // MARK: - Demo Tab

    private var visualDemoView: some View {
        VStack(spacing: 10) {
            deviceSelector
            Text(viewModel.statusMessage).font(.system(size: 12, design: .rounded)).foregroundColor(.secondary)
            controlsView
            rawHapticTestingView
            pressureReadoutView(size: 36)
            Canvas { context, size in
                viewModel.touchData.forEach { touch in
                    let path = makeEllipse(touch: touch, size: size)
                    context.fill(path, with: .color(.primary.opacity(Double(touch.total))))
                }
            }
            .frame(width: 540, height: 340).border(Color.primary)
        }.padding(16)
    }

    // MARK: - Raw Tab

    private var rawPressureView: some View {
        VStack {
            Spacer()
            Text(viewModel.currentPressureText)
                .font(.system(size: 72, weight: .semibold, design: .monospaced)).monospacedDigit()
            Spacer()
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(20)
    }

    // MARK: - Guided Tab

    private var guidedPressureView: some View {
        VStack(spacing: 14) {
            guidedHeaderView
            guidedInstructionView
            guidedTrackpadView
            guidedDetailView
        }.padding(20)
    }

    // MARK: - Visualise Tab

    private var forceVisualiseView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "waveform.path.ecg").font(.system(size: 16, weight: .medium))
                Text("Visualise").font(.system(size: 24, weight: .semibold, design: .rounded))
                Text("(Experimental)").font(.system(size: 12, weight: .medium, design: .rounded)).foregroundColor(.secondary)
            }
            .padding(.horizontal, 18).padding(.vertical, 8).liquidGlassCapsule()
            
            ZStack {
                VStack(spacing: 10) {
                    visualiseControls
                    
                    Canvas { context, size in
                        drawVisualiseBackground(in: &context, size: size)
                        switch viewModel.visualisationMode {
                        case .combined:
                            drawPressurePaint(in: &context, size: size)
                            drawPressureFabric(in: &context, size: size)
                        case .fabric:
                            drawPressureFabric(in: &context, size: size)
                        case .spray:
                            drawPressurePaint(in: &context, size: size)
                            drawCurrentTouchTargets(in: &context, size: size)
                        }
                    }
                    .frame(width: 580, height: 420)
                    .liquidGlassRounded(cornerRadius: 24)
                    .shadow(color: .black.opacity(0.18), radius: 18, x: 0, y: 10)
                }
                .blur(radius: viewModel.isVisualisationActive ? 0 : 20)
                .opacity(viewModel.isVisualisationActive ? 1 : 0.3)
                .disabled(!viewModel.isVisualisationActive)
                
                if !viewModel.isVisualisationActive {
                    Button {
                        withAnimation { viewModel.isVisualisationActive = true }
                    } label: {
                        VStack(spacing: 12) {
                            Image(systemName: "play.fill").font(.system(size: 32))
                            Text("Start Visualisation").font(.system(size: 18, weight: .bold, design: .rounded))
                            Text("Enable mesh & spraypaint (CPU intensive)").font(.system(size: 12)).foregroundColor(.secondary)
                        }
                        .padding(32)
                        .liquidGlassRounded(cornerRadius: 30)
                    }
                    .buttonStyle(.plain)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            
            forceGraphView
            HStack(spacing: 1) {
                guidedStatCard(title: "Touches", value: "\(viewModel.touchData.count)")
                guidedStatCard(title: "Pressure", value: viewModel.currentPressureText)
                guidedStatCard(title: "Peak", value: String(format: "%.1f", viewModel.sessionPeakPressure))
                guidedStatCard(title: "Paint", value: "\(viewModel.pressurePaintSamples.count)")
            }.padding(4).liquidGlassRounded(cornerRadius: 18)
        }
        .padding(16)
        .onDisappear { viewModel.isVisualisationActive = false }
    }

    private var visualiseControls: some View {
        HStack(spacing: 10) {
            Picker("Mode", selection: $viewModel.visualisationMode) {
                ForEach(ForceVisualisationMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
            }.pickerStyle(.segmented).frame(width: 260)
            Toggle("3D", isOn: $viewModel.is3DView).toggleStyle(.switch)
                .disabled(viewModel.visualisationMode == .spray)
            Button("Clear") { viewModel.clearPressurePaint() }.buttonStyle(.bordered).controlSize(.small)
        }.padding(.horizontal, 12).padding(.vertical, 6).liquidGlassCapsule()
    }

    // MARK: - Guided Sub-views

    private var guidedHeaderView: some View {
        HStack(spacing: 8) {
            Image(systemName: "scalemass.fill")
                .font(.system(size: 16, weight: .medium))
            Text("Accurate")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
            Text("(Experimental)")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 18).padding(.vertical, 8).liquidGlassCapsule()
    }

    private var guidedInstructionView: some View {
        VStack(spacing: 4) {
            Text(guidedTitle)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.85)
            Text(guidedSubtitle)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.secondary).multilineTextAlignment(.center)
                .lineLimit(1).minimumScaleFactor(0.78).frame(maxWidth: 480)
        }.contentTransition(.opacity)
    }

    private var guidedTrackpadView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24).fill(Color.primary.opacity(0.025))
            RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.14), lineWidth: 1)
            RoundedRectangle(cornerRadius: 24)
                .trim(from: 0, to: guidedBorderProgress)
                .stroke(guidedFillColor, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .padding(3)
            guidedTrackpadContent
        }
        .frame(width: 480, height: 280)
        .liquidGlassRounded(cornerRadius: 24)
        .shadow(color: .black.opacity(0.15), radius: 14, x: 0, y: 8)
        .animation(.spring(response: 0.45, dampingFraction: 0.88), value: viewModel.guidedProgress)
        .animation(.spring(response: 0.5, dampingFraction: 0.9), value: viewModel.guidedStep)
    }

    @ViewBuilder
    private var guidedTrackpadContent: some View {
        switch viewModel.guidedStep {
        case .baseline: guidedTrackpadCenter(value: guidedCountdownText, label: "Hold steady")
        case .placeObject: guidedTrackpadCenter(value: "Now", label: "Place the object")
        case .stabilizing: guidedTrackpadCenter(value: guidedCountdownText, label: "Stabilising")
        case .result:
            VStack(spacing: 8) {
                Image(systemName: viewModel.comparisonEmoji)
                    .font(.system(size: 24, weight: .light))
                    .foregroundColor(.secondary)
                Text(viewModel.estimatedWeightText)
                    .font(.system(size: 56, weight: .semibold, design: .rounded)).monospacedDigit()
                Text(viewModel.comparisonText)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary).multilineTextAlignment(.center)
                    .lineLimit(2).frame(maxWidth: 380)
            }
        }
    }

    private var guidedDetailView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 1) {
                guidedStatCard(title: "Baseline", value: viewModel.baselinePressureText, icon: "arrow.down.to.line")
                guidedStatCard(title: "Live", value: viewModel.currentPressureText, icon: "waveform")
                guidedStatCard(title: "Pressure", value: viewModel.guidedLoadPressureText, icon: "gauge.medium")
                guidedStatCard(title: "Estimate", value: viewModel.estimatedWeightText, icon: "scalemass")
            }.padding(5).liquidGlassRounded(cornerRadius: 22)
            HStack(spacing: 12) {
                Image(systemName: "info.circle")
                    .font(.system(size: 11)).foregroundColor(.secondary)
                Text("Estimate only")
                    .font(.system(size: 13, weight: .medium, design: .rounded)).foregroundColor(.secondary)
                Button { viewModel.resetGuidedMeasurement() } label: {
                    Label("Start Over", systemImage: "arrow.counterclockwise")
                }.buttonStyle(.bordered).controlSize(.regular)
            }
        }
    }

    private func guidedStatCard(title: String, value: String, icon: String = "") -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                if !icon.isEmpty {
                    Image(systemName: icon)
                        .font(.system(size: 9, weight: .medium))
                }
                Text(title)
            }
            .font(.system(size: 11, weight: .medium, design: .rounded)).foregroundColor(.secondary)
            Text(value).font(.system(size: 20, weight: .semibold, design: .monospaced))
                .monospacedDigit().minimumScaleFactor(0.72).lineLimit(1)
        }
        .frame(width: 126, height: 58)
        .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 16))
    }

    private func guidedTrackpadCenter(value: String, label: String) -> some View {
        VStack(spacing: 8) {
            Text(value).font(.system(size: 62, weight: .semibold, design: .rounded)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.78)
            Text(label).font(.system(size: 17, weight: .semibold, design: .rounded)).foregroundColor(.secondary)
        }
    }

    private var guidedTitle: String {
        switch viewModel.guidedStep {
        case .baseline: "Calibrate finger"
        case .placeObject: "Place object now"
        case .stabilizing: "Stabilising"
        case .result: "Result"
        }
    }

    private var guidedSubtitle: String {
        switch viewModel.guidedStep {
        case .baseline: "Hold one finger steady for 3 seconds"
        case .placeObject: "Keep your finger down and add the object"
        case .stabilizing: "Hold still for \(guidedCountdownText)"
        case .result: "Baseline subtracted"
        }
    }

    private var guidedCountdownText: String {
        let remaining = max(0, Int(ceil(3 - (viewModel.guidedProgress * 3))))
        return "\(remaining)s"
    }

    private var guidedFillColor: Color {
        switch viewModel.guidedStep {
        case .baseline: .blue
        case .placeObject: .blue
        case .stabilizing: .yellow
        case .result: .mint
        }
    }

    private var guidedBorderProgress: Double {
        switch viewModel.guidedStep {
        case .baseline: viewModel.guidedProgress
        case .placeObject: 0
        case .stabilizing: viewModel.guidedProgress
        case .result: min(1, max(0.08, Double(viewModel.guidedLoadPressure) / 40))
        }
    }

    // MARK: - Controls

    private var deviceSelector: some View {
        Group {
            if !viewModel.availableDevices.isEmpty {
                VStack(alignment: .leading) {
                    Text("Trackpad Device:").font(.headline)
                    Picker("Select Device", selection: Binding(
                        get: { viewModel.selectedDevice },
                        set: { device in if let device = device { viewModel.selectDevice(device) } }
                    )) {
                        ForEach(viewModel.availableDevices, id: \.self) { device in
                            Text("\(device.deviceName) (ID: \(device.deviceID))").tag(device as OMSDeviceInfo?)
                        }
                    }.pickerStyle(MenuPickerStyle())
                }.padding(.bottom)
            }
        }
    }

    private var controlsView: some View {
        HStack(spacing: 20) {
            if viewModel.isListening {
                Button { viewModel.stop() } label: { Text("Stop") }
            } else {
                Button { viewModel.start() } label: { Text("Start") }
            }
            if viewModel.isHapticEnabled {
                Button { viewModel.stopHaptics() } label: { Text("Stop Haptics").foregroundColor(.red) }
            } else {
                Button { viewModel.startHaptics() } label: { Text("Start Haptics").foregroundColor(.green) }
            }
        }
    }

    @ViewBuilder
    private var rawHapticTestingView: some View {
        if viewModel.isHapticEnabled {
            VStack(alignment: .leading, spacing: 10) {
                Text("Raw Haptic Testing:").font(.headline)
                Text("Known Working IDs: 1, 2, 3, 4, 5, 6, 15, 16").font(.caption).foregroundColor(.secondary)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Actuation ID:").font(.caption)
                        TextField("ID", text: $viewModel.customActuationID).textFieldStyle(.roundedBorder).frame(width: 80)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Unknown1 (UInt32):").font(.caption)
                        TextField("0", text: $viewModel.customUnknown1).textFieldStyle(.roundedBorder).frame(width: 80)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Unknown2 (Float):").font(.caption)
                        TextField("1.0", text: $viewModel.customUnknown2).textFieldStyle(.roundedBorder).frame(width: 80)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Unknown3 (Float):").font(.caption)
                        TextField("2.0", text: $viewModel.customUnknown3).textFieldStyle(.roundedBorder).frame(width: 80)
                    }
                    Button("Trigger") { viewModel.triggerRawHaptic() }
                        .buttonStyle(.borderedProminent).keyboardShortcut(.return, modifiers: [])
                }.onSubmit { viewModel.triggerRawHaptic() }
            }.padding(.bottom)
        }
    }

    private func pressureReadoutView(size: CGFloat) -> some View {
        VStack(spacing: 6) {
            Text("Current Pressure").font(.headline)
            Text(viewModel.currentPressureText)
                .font(.system(size: size, weight: .semibold, design: .monospaced)).monospacedDigit()
        }.frame(maxWidth: .infinity).padding(.vertical, 8)
    }

    // MARK: - Drawing Helpers

    private func makeEllipse(touch: OMSTouchData, size: CGSize) -> Path {
        let x = Double(touch.position.x) * size.width
        let y = Double(1.0 - touch.position.y) * size.height
        let u = size.width / 100.0
        let w = Double(touch.axis.major) * u
        let h = Double(touch.axis.minor) * u
        return Path(ellipseIn: CGRect(x: -0.5 * w, y: -0.5 * h, width: w, height: h))
            .rotation(.radians(Double(-touch.angle)), anchor: .topLeading)
            .offset(x: x, y: y).path(in: CGRect(origin: .zero, size: size))
    }

    private func drawVisualiseBackground(in context: inout GraphicsContext, size: CGSize) {
        let r = CGRect(x: 44, y: 60, width: size.width - 88, height: size.height - 116)
        let stage = Path(roundedRect: r, cornerRadius: 28)
        context.fill(stage, with: .linearGradient(
            Gradient(colors: [Color.white.opacity(0.06), Color.cyan.opacity(0.025), Color.black.opacity(0.04)]),
            startPoint: CGPoint(x: r.minX, y: r.minY), endPoint: CGPoint(x: r.maxX, y: r.maxY)))
        context.stroke(stage, with: .color(.white.opacity(0.16)), lineWidth: 1)
    }

    private func drawPressurePaint(in context: inout GraphicsContext, size: CGSize) {
        let rect = visualTrackpadRect(in: size)
        for sample in viewModel.pressurePaintSamples {
            let pressure = CGFloat(sample.pressure)
            let point = CGPoint(x: rect.minX + CGFloat(sample.x) * rect.width, y: rect.maxY - CGFloat(sample.y) * rect.height)
            let radius = (6 + min(38, pressure * 0.52)) * CGFloat(sample.radiusSeed)
            let opacity = min(0.88, 0.14 + pressure / 65)
            let paintRect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
            let coreColor = Color(hue: sample.hue, saturation: 0.7, brightness: 0.95)
            let edgeColor = Color(hue: sample.hue + 0.06, saturation: 0.5, brightness: 0.8)
            context.fill(Path(ellipseIn: paintRect), with: .radialGradient(
                Gradient(colors: [coreColor.opacity(opacity), edgeColor.opacity(opacity * 0.4), Color.clear]),
                center: point, startRadius: 1, endRadius: radius))
        }
    }

    private func drawCurrentTouchTargets(in context: inout GraphicsContext, size: CGSize) {
        let rect = visualTrackpadRect(in: size)
        for touch in viewModel.touchData {
            let pressure = CGFloat(touch.pressure)
            let point = CGPoint(x: rect.minX + CGFloat(touch.position.x) * rect.width, y: rect.maxY - CGFloat(touch.position.y) * rect.height)
            let radius = 18 + min(44, pressure * 0.65)
            let target = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
            context.stroke(Path(ellipseIn: target), with: .color(.white.opacity(0.72)), lineWidth: 1.5)
            context.stroke(Path(ellipseIn: target.insetBy(dx: radius * 0.38, dy: radius * 0.38)), with: .color(.cyan.opacity(0.9)), lineWidth: 2)
        }
    }

    private func drawPressureFabric(in context: inout GraphicsContext, size: CGSize) {
        let cols = 30, rows = 20
        let rect = visualTrackpadRect(in: size)
        let w = rect.width, h = rect.height, o = rect.origin
        for row in 0...rows {
            for col in 0..<cols {
                let p1 = meshPoint(column: col, row: row, columns: cols, rows: rows, origin: o, width: w, height: h)
                let p2 = meshPoint(column: col + 1, row: row, columns: cols, rows: rows, origin: o, width: w, height: h)
                let dep = meshDepression(at: CGPoint(x: CGFloat(col) / CGFloat(cols), y: 1 - CGFloat(row) / CGFloat(rows)))
                let dn = min(1.0, dep / 30.0)
                let hue = 0.52 - dn * 0.28
                let opacity = viewModel.touchData.isEmpty ? 0.3 : (0.45 + dn * 0.45)
                var seg = Path(); seg.move(to: p1); seg.addLine(to: p2)
                context.stroke(seg, with: .color(Color(hue: hue, saturation: 0.5 + dn * 0.4, brightness: 0.85 + dn * 0.15).opacity(opacity)), lineWidth: 0.8 + dn * 1.2)
            }
        }
        for col in 0...cols {
            for row in 0..<rows {
                let p1 = meshPoint(column: col, row: row, columns: cols, rows: rows, origin: o, width: w, height: h)
                let p2 = meshPoint(column: col, row: row + 1, columns: cols, rows: rows, origin: o, width: w, height: h)
                let dep = meshDepression(at: CGPoint(x: CGFloat(col) / CGFloat(cols), y: 1 - CGFloat(row) / CGFloat(rows)))
                let dn = min(1.0, dep / 30.0)
                let opacity = viewModel.touchData.isEmpty ? 0.25 : (0.4 + dn * 0.4)
                var seg = Path(); seg.move(to: p1); seg.addLine(to: p2)
                context.stroke(seg, with: .color(Color(hue: 0.52 - dn * 0.28, saturation: 0.5 + dn * 0.35, brightness: 0.85).opacity(opacity)), lineWidth: 0.7 + dn * 1.0)
            }
        }
    }

    private func meshPoint(column: Int, row: Int, columns: Int, rows: Int, origin: CGPoint, width: CGFloat, height: CGFloat) -> CGPoint {
        let nx = CGFloat(column) / CGFloat(columns), ny = CGFloat(row) / CGFloat(rows)
        let dep = meshDepression(at: CGPoint(x: nx, y: 1 - ny))
        var bx = origin.x + nx * width, by = origin.y + ny * height
        if viewModel.is3DView {
            bx = (nx - ny) * (width * 0.5) + origin.x + width * 0.5
            by = (nx + ny) * (height * 0.3) + origin.y + height * 0.2
        }
        return CGPoint(x: bx + (nx - 0.5) * dep * 0.26, y: by + dep)
    }

    private func meshDepression(at point: CGPoint) -> CGFloat {
        let touches = viewModel.touchData
        guard !touches.isEmpty else { return 0 }
        
        var totalDepression: CGFloat = 0
        for touch in touches {
            let dx = point.x - CGFloat(touch.position.x)
            let dy = point.y - CGFloat(touch.position.y)
            let distSq = dx * dx + dy * dy
            if distSq < 0.25 { // Only calculate influence if within a reasonable range (0.5 units)
                totalDepression += exp(-distSq * 16) * CGFloat(touch.pressure) * 2.4
            }
        }
        return totalDepression
    }

    private func visualTrackpadRect(in size: CGSize) -> CGRect {
        CGRect(x: 44, y: 60, width: size.width - 88, height: size.height - 116)
    }

    // MARK: - Force Graph

    private var forceGraphView: some View {
        VStack(spacing: 2) {
            HStack {
                Text("Force Graph").font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundColor(.secondary)
                Spacer()
                Text("Peak: \(String(format: "%.1f", viewModel.sessionPeakPressure))")
                    .font(.system(size: 10, weight: .medium, design: .monospaced)).foregroundColor(.secondary)
                Button("Reset") { viewModel.resetSessionPeak() }
                    .font(.system(size: 10)).buttonStyle(.plain).foregroundColor(.accentColor)
            }.padding(.horizontal, 10)
            Canvas { context, size in
                let history = viewModel.forceHistory
                guard history.count > 1 else { return }
                let maxVal = max(history.max() ?? 1, 5)
                let stepX = size.width / CGFloat(history.count - 1)
                for i in 1..<4 {
                    let y = size.height * CGFloat(i) / 4.0
                    var line = Path(); line.move(to: CGPoint(x: 0, y: y)); line.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(line, with: .color(.white.opacity(0.06)), lineWidth: 0.5)
                }
                var fillPath = Path(); fillPath.move(to: CGPoint(x: 0, y: size.height))
                for (i, val) in history.enumerated() {
                    fillPath.addLine(to: CGPoint(x: CGFloat(i) * stepX, y: size.height - (CGFloat(val) / CGFloat(maxVal)) * size.height))
                }
                fillPath.addLine(to: CGPoint(x: size.width, y: size.height)); fillPath.closeSubpath()
                context.fill(fillPath, with: .linearGradient(
                    Gradient(colors: [Color.cyan.opacity(0.2), Color.blue.opacity(0.05), Color.clear]),
                    startPoint: .init(x: size.width / 2, y: 0), endPoint: .init(x: size.width / 2, y: size.height)))
                var linePath = Path()
                for (i, val) in history.enumerated() {
                    let pt = CGPoint(x: CGFloat(i) * stepX, y: size.height - (CGFloat(val) / CGFloat(maxVal)) * size.height)
                    if i == 0 { linePath.move(to: pt) } else { linePath.addLine(to: pt) }
                }
                context.stroke(linePath, with: .linearGradient(
                    Gradient(colors: [.cyan.opacity(0.6), .blue.opacity(0.8), .purple.opacity(0.7)]),
                    startPoint: .init(x: 0, y: 0), endPoint: .init(x: size.width, y: 0)), lineWidth: 1.5)
            }.frame(height: 60)
        }.padding(8).liquidGlassRounded(cornerRadius: 14)
    }
}

// MARK: - Liquid Glass Extensions

extension View {
    @ViewBuilder
    func liquidGlassCapsule() -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: Capsule())
                .contentShape(Capsule())
        } else {
            self
                .background(Capsule().fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(LinearGradient(colors: [.white.opacity(0.12), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom))))
                .overlay(Capsule().stroke(LinearGradient(colors: [.white.opacity(0.25), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                .contentShape(Capsule())
        }
    }

    @ViewBuilder
    func liquidGlassRounded(cornerRadius: CGFloat) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: cornerRadius))
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            let shape = RoundedRectangle(cornerRadius: cornerRadius)
            self
                .background(shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.1), .white.opacity(0.02)], startPoint: .top, endPoint: .bottom))))
                .overlay(shape.stroke(LinearGradient(colors: [.white.opacity(0.22), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
                .shadow(color: .black.opacity(0.06), radius: 6, y: 3)
                .contentShape(shape)
        }
    }
}

struct AboutView: View {
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("TrackForce")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            
            Text("Version 1.3.4")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .padding(.top, -15)

            VStack(spacing: 8) {
                Text("Developer: Rushil Sunder")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                
                Text("Credits: Open Multi Touch support repo from krishkrosh")
                    .font(.system(size: 14, design: .rounded))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
            }
            .padding(.horizontal, 20)

            Button(action: {
                // Donate action placeholder
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill")
                        .foregroundColor(.pink)
                    Text("Donate")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .liquidGlassRounded(cornerRadius: 12)
            .padding(.top, 10)

            Spacer()

            Button("Close") {
                presentationMode.wrappedValue.dismiss()
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .padding(30)
        .frame(width: 400, height: 380)
    }
}

#Preview {
    ContentView()
}
