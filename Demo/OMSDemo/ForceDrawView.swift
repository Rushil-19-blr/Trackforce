import SwiftUI
import AppKit

struct ForceDrawView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                header
                instructions
                if let feedback = viewModel.gestureFeedback {
                    feedbackBanner(feedback)
                }
                drawCanvas
                gesturesList
                Spacer(minLength: 0)
                killSwitchHint
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
            .padding(.bottom, 50)
            .animation(.easeInOut(duration: 0.3), value: viewModel.gestureFeedback)
                
            if viewModel.isAddingGestureShortcut { AddGestureOverlay(viewModel: viewModel) }
        }
    }

    private var header: some View {
        ZStack {
            Text("Force Gestures")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .padding(.horizontal, 18).padding(.vertical, 8)
                .liquidGlassCapsule()
                
            HStack {
                Spacer()
                Button { viewModel.isAddingGestureShortcut = true } label: {
                    Label("Add Gesture", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        }
    }

    private var instructions: some View {
        Text("Hold Option + Command (⌥⌘) and draw a shape on the trackpad.")
            .font(.system(size: 13, design: .rounded))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
    }

    private func feedbackBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.green)
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .liquidGlassCapsule()
        .transition(.opacity)
    }

    private var drawCanvas: some View {
        Canvas { context, size in
            guard !viewModel.currentStrokePoints.isEmpty else { return }
            var path = Path()
            
            // The points are (0...1, 0...1). We scale them to the canvas size.
            // Also Y is flipped (OMS 0 is bottom, SwiftUI 0 is top)
            for (index, pt) in viewModel.currentStrokePoints.enumerated() {
                let scaledPoint = CGPoint(x: pt.x * size.width, y: (1.0 - pt.y) * size.height)
                if index == 0 {
                    path.move(to: scaledPoint)
                } else {
                    path.addLine(to: scaledPoint)
                }
            }
            context.stroke(path, with: .color(.accentColor), lineWidth: 4)
        }
        .frame(width: 480, height: 300)
        .liquidGlassRounded(cornerRadius: 20)
        .padding(.horizontal, 16)
    }

    private var gesturesList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach($viewModel.gestureShortcuts) { $shortcut in
                    gestureRow(shortcut: $shortcut)
                }
            }.padding(.horizontal, 16)
        }
    }

    private func gestureRow(shortcut: Binding<ContentViewModel.GestureShortcut>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "scribble.variable")
                .font(.system(size: 20))
                .foregroundColor(.secondary)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(shortcut.wrappedValue.template.name)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                
                let appName = getAppName(for: shortcut.wrappedValue.action)
                Menu {
                    Section("Installed Apps") {
                        ForEach(viewModel.installedApps, id: \.bundleIdentifier) { app in
                            Button {
                                shortcut.wrappedValue.action = .launchApp(bundleIdentifier: app.bundleIdentifier, appName: app.name)
                                viewModel.objectWillChange.send() // Force save
                            } label: {
                                Label(app.name, systemImage: "app")
                            }
                        }
                    }
                    
                    Section("Native Shortcuts") {
                        ForEach(viewModel.availableMacShortcuts, id: \.self) { name in
                            Button {
                                shortcut.wrappedValue.action = .runMacShortcut(name: name)
                                viewModel.objectWillChange.send() // Force save
                            } label: {
                                Label(name, systemImage: "command")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(appName)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Toggle("", isOn: shortcut.isEnabled).toggleStyle(.switch).labelsHidden()

            Button {
                viewModel.removeGestureShortcut(id: shortcut.wrappedValue.id)
            } label: {
                Image(systemName: "trash")
                    .foregroundColor(.red.opacity(0.8))
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .padding(.leading, 8)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassRounded(cornerRadius: 14)
        .opacity(shortcut.wrappedValue.isEnabled ? 1.0 : 0.5)
    }

    private func getAppName(for action: ShortcutAction) -> String {
        switch action {
        case .launchApp(_, let appName): return appName
        case .pasteText(_): return "Paste Text"
        case .runMacShortcut(let name): return "Shortcut: \(name)"
        }
    }

    private var killSwitchHint: some View {
        HStack(spacing: 6) {
            Image(systemName: "power.circle.fill")
                .font(.system(size: 11)).foregroundColor(.orange)
            Text("Hold ⌥⌘ + Force Click for 3 seconds to disable monitoring")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .liquidGlassRounded(cornerRadius: 10)
    }

    private var settingsButton: some View {
        Button { viewModel.showExperimentalView = true } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 14))
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
        .liquidGlassCapsule()
    }
}

// MARK: - Add Gesture Overlay

struct AddGestureOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture { viewModel.isAddingGestureShortcut = false }
            VStack(spacing: 16) {
                Image(systemName: "scribble.variable")
                    .font(.system(size: 28)).foregroundColor(.accentColor)
                Text("New Gesture")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                
                Text("Hold ⌥⌘ and draw on the trackpad to record.")
                    .font(.system(size: 13, design: .rounded)).foregroundColor(.secondary)
                
                Canvas { context, size in
                    let points = viewModel.recordedGesturePoints ?? viewModel.currentStrokePoints
                    guard !points.isEmpty else { return }
                    var path = Path()
                    for (index, pt) in points.enumerated() {
                        let scaledPoint = CGPoint(x: pt.x * size.width, y: (1.0 - pt.y) * size.height)
                        if index == 0 { path.move(to: scaledPoint) } else { path.addLine(to: scaledPoint) }
                    }
                    context.stroke(path, with: .color(viewModel.recordedGesturePoints != nil ? .green : .accentColor), lineWidth: 4)
                }
                .frame(width: 300, height: 180).border(Color.secondary.opacity(0.3))
                .background(Color.primary.opacity(0.05))

                HStack {
                    Text("Name:").font(.system(size: 14, weight: .medium))
                    TextField("e.g. Star", text: $viewModel.newGestureName)
                        .textFieldStyle(.roundedBorder).frame(width: 180)
                }
                
                Picker("Type", selection: $viewModel.newGestureType) {
                    Text("Launch App").tag(0)
                    Text("Paste Text").tag(1)
                    Text("Mac Shortcut").tag(2)
                }.pickerStyle(.segmented).frame(width: 260)

                if viewModel.newGestureType == 0 {
                    Picker("Application", selection: $viewModel.newGestureAppIndex) {
                        ForEach(viewModel.installedApps.indices, id: \.self) { i in
                            Text(viewModel.installedApps[i].name).tag(i)
                        }
                    }.frame(width: 260)
                } else if viewModel.newGestureType == 1 {
                    TextField("Text to paste", text: $viewModel.newGestureText)
                        .textFieldStyle(.roundedBorder).frame(width: 260)
                } else {
                    Picker("Shortcut", selection: $viewModel.selectedMacShortcutIndex) {
                        ForEach(viewModel.availableMacShortcuts.indices, id: \.self) { i in
                            Text(viewModel.availableMacShortcuts[i]).tag(i)
                        }
                    }.frame(width: 260)
                }

                HStack(spacing: 12) {
                    Button("Cancel") { viewModel.isAddingGestureShortcut = false }
                        .buttonStyle(.bordered)
                    Button("Save") { viewModel.confirmAddGesture() }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.newGestureName.isEmpty || viewModel.recordedGesturePoints == nil)
                }
            }
            .padding(30)
            .background(Color(NSColor.windowBackgroundColor))
            .cornerRadius(20)
            .shadow(radius: 20)
        }
    }
}
