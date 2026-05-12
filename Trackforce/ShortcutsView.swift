import SwiftUI
import AppKit
import OpenMultitouchSupport

struct ShortcutsView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                header
                if let feedback = viewModel.shortcutFeedback {
                    feedbackBanner(feedback)
                }
                pressureIndicator
                thresholdRow
                shortcutsList
                
                killSwitchHint
                    .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
            .padding(.bottom, 40) // Leave room for global footer
            .animation(.easeInOut(duration: 0.3), value: viewModel.shortcutFeedback)

            if viewModel.isCalibrating { CalibrationOverlay(viewModel: viewModel) }
            if viewModel.isAddingShortcut { AddShortcutOverlay(viewModel: viewModel) }
        }
    }

    private var killSwitchHint: some View {
        HStack(spacing: 4) {
            Image(systemName: "power.circle.fill")
                .foregroundColor(.orange).font(.system(size: 10))
            Text("Hold ⌥⌘ + Force Click (3s) to Disable Monitoring")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.secondary.opacity(0.8))
        }
        .padding(.horizontal, 10).padding(.vertical, 4)
        .liquidGlassCapsule()
    }

    private var header: some View {
        Text("Force Touch Shortcuts")
            .font(.system(size: 24, weight: .semibold, design: .rounded))
            .padding(.horizontal, 18).padding(.vertical, 8)
            .liquidGlassCapsule()
    }

    private func feedbackBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: feedbackIcon(for: text))
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(feedbackColor(for: text))
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .liquidGlassCapsule()
        .transition(.opacity)
    }

    private func feedbackIcon(for text: String) -> String {
        if text.contains("Launched") || text.contains("Threshold set") || text.contains("Pasted") || text.contains("Executed") {
            return "checkmark.circle.fill"
        } else if text.contains("disabled") {
            return "pause.circle.fill"
        } else if text.contains("Failed") || text.contains("not found") || text.contains("Error") {
            return "xmark.circle.fill"
        }
        return "info.circle.fill"
    }

    private func feedbackColor(for text: String) -> Color {
        if text.contains("Launched") || text.contains("Threshold set") || text.contains("Pasted") || text.contains("Executed") {
            return .green
        } else if text.contains("disabled") {
            return .orange
        } else if text.contains("Failed") || text.contains("not found") || text.contains("Error") {
            return .red
        }
        return .blue
    }



    private var instructions: some View {
        Text("Press a key while applying force on the trackpad to trigger a shortcut.\nPressure must exceed the threshold for each shortcut.")
            .font(.system(size: 12, design: .rounded))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
    }

    private var pressureIndicator: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 12)).foregroundColor(.secondary)
            Text("Current Pressure:")
                .font(.system(size: 13, weight: .medium)).foregroundColor(.secondary)
            Text(viewModel.currentPressureText)
                .font(.system(size: 18, weight: .bold, design: .monospaced)).monospacedDigit()
        }
        .padding(8).liquidGlassRounded(cornerRadius: 12)
    }

    private var thresholdRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 11)).foregroundColor(.secondary)
            Text("Threshold: \(String(format: "%.1f", viewModel.globalThreshold))")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(.secondary)
            Button { viewModel.startCalibration() } label: {
                Label("Calibrate", systemImage: "tuningfork")
            }.buttonStyle(.borderedProminent).controlSize(.large)
            Spacer()
            Button { viewModel.isAddingShortcut = true } label: {
                Label("Add Shortcut", systemImage: "plus.circle.fill")
            }.buttonStyle(.bordered).controlSize(.large)
        }.padding(.horizontal, 16)
    }

    private var shortcutsList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach(viewModel.shortcuts) { shortcut in
                    shortcutRow(shortcut)
                }
            }.padding(.horizontal, 16)
        }
    }

    private func shortcutRow(_ shortcut: ForceTouchShortcut) -> some View {
        HStack(spacing: 12) {
            // App icon
            if let icon = viewModel.appIcon(for: shortcut) {
                Image(nsImage: icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.secondary)
                    .frame(width: 32, height: 32)
            }

            // Key badge
            Text(shortcut.keyCharacter)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .frame(width: 30, height: 30)
                .background(shortcut.isEnabled ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 2) {
                Text(shortcut.appName)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                HStack(spacing: 4) {
                    Image(systemName: "gauge.medium")
                        .font(.system(size: 9))
                    Text("\(String(format: "%.0f", shortcut.pressureThreshold))")
                        .font(.system(size: 11, design: .monospaced))
                }.foregroundColor(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { shortcut.isEnabled },
                set: { _ in viewModel.toggleShortcut(shortcut) }
            )).toggleStyle(.switch).labelsHidden()

            Button(role: .destructive) { viewModel.removeShortcut(shortcut) } label: {
                Image(systemName: "trash").font(.system(size: 12))
            }.buttonStyle(.plain).foregroundColor(.red.opacity(0.7))
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassRounded(cornerRadius: 14)
        .opacity(shortcut.isEnabled ? 1.0 : 0.5)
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

// MARK: - Calibration Overlay

struct CalibrationOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    private var bgColor: Color {
        let p = min(1.0, Double(viewModel.calibrationPressure) / 300.0)
        return Color(hue: 0.6 - p * 0.6, saturation: 0.7, brightness: 0.3 + p * 0.4)
    }

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea().opacity(0.92)
            VStack(spacing: 20) {
                Image(systemName: "tuningfork")
                    .font(.system(size: 36, weight: .light))
                    .foregroundColor(.white.opacity(0.6))
                Text("Set Force Threshold")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Press the trackpad at your desired threshold pressure,\nthen hit Space to confirm.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                Spacer()
                Text(String(format: "%.1f", viewModel.calibrationPressure))
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)
                Text("Current Force")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                HStack(spacing: 20) {
                    Button("Cancel") { viewModel.cancelCalibration() }
                        .keyboardShortcut(.escape, modifiers: [])
                        .buttonStyle(.bordered).tint(.white)
                    Button("Set Threshold (Space)") { viewModel.confirmCalibration() }
                        .keyboardShortcut(.space, modifiers: [])
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding(40)
        }
        .transition(.opacity)
    }
}

// MARK: - Add Shortcut Overlay

struct AddShortcutOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture { viewModel.isAddingShortcut = false }
            VStack(spacing: 16) {
                Image(systemName: "plus.rectangle.on.rectangle.fill")
                    .font(.system(size: 28)).foregroundColor(.accentColor)
                Text("New Shortcut")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                HStack {
                    Text("Key:").font(.system(size: 14, weight: .medium))
                    TextField("e.g. F", text: $viewModel.newShortcutKey)
                        .textFieldStyle(.roundedBorder).frame(width: 60)
                }
                Picker("Type", selection: $viewModel.newShortcutType) {
                    Text("Launch App").tag(0)
                    Text("Paste Text").tag(1)
                    Text("Mac Shortcut").tag(2)
                    Text("AppleScript").tag(3)
                }.pickerStyle(.segmented).frame(width: 300)

                if viewModel.newShortcutType == 0 {
                    Picker("Application", selection: $viewModel.selectedAppIndex) {
                        ForEach(viewModel.installedApps.indices, id: \.self) { i in
                            Text(viewModel.installedApps[i].name).tag(i)
                        }
                    }.frame(width: 260)
                } else if viewModel.newShortcutType == 1 {
                    TextField("Text to paste", text: $viewModel.newShortcutText)
                        .textFieldStyle(.roundedBorder).frame(width: 260)
                } else if viewModel.newShortcutType == 2 {
                    Picker("Shortcut", selection: $viewModel.selectedMacShortcutIndex) {
                        ForEach(viewModel.availableMacShortcuts.indices, id: \.self) { i in
                            Text(viewModel.availableMacShortcuts[i]).tag(i)
                        }
                    }.frame(width: 260)
                } else {
                    TextEditor(text: $viewModel.newShortcutText)
                        .font(.system(size: 11, design: .monospaced))
                        .frame(height: 80)
                        .padding(4)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(8)
                        .frame(width: 300)
                }

                HStack(spacing: 12) {
                    Button("Cancel") { viewModel.isAddingShortcut = false }
                        .buttonStyle(.bordered)
                    Button("Add") { viewModel.confirmAddShortcut() }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.newShortcutKey.isEmpty)
                }
            }
            .padding(30)
            .frame(width: 340)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
        .transition(.opacity)
    }
}
