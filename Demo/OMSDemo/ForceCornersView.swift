import SwiftUI
import AppKit

struct ForceCornersView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                header
                instructions
                if let feedback = viewModel.shortcutFeedback, feedback.starts(with: "Corner") {
                    feedbackBanner(feedback)
                }
                cornersList
                Spacer(minLength: 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
            .padding(.bottom, 50)
            .animation(.easeInOut(duration: 0.3), value: viewModel.shortcutFeedback)
        }
    }

    private var header: some View {
        Text("Force Corners")
            .font(.system(size: 24, weight: .semibold, design: .rounded))
            .padding(.horizontal, 18).padding(.vertical, 8)
            .liquidGlassCapsule()
    }

    private var instructions: some View {
        Text("Hold Command (⌘) and swipe inward from a corner of the trackpad.")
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

    private var cornersList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach($viewModel.cornerShortcuts) { $shortcut in
                    cornerRow(shortcut: $shortcut)
                }
            }.padding(.horizontal, 16)
        }
    }

    private func cornerRow(shortcut: Binding<ContentViewModel.CornerShortcut>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: iconName(for: shortcut.wrappedValue.corner))
                .font(.system(size: 18))
                .foregroundColor(.secondary)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(shortcut.wrappedValue.corner.rawValue)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                let appName = getAppName(for: shortcut.wrappedValue.action)
                Menu {
                    ForEach(viewModel.installedApps, id: \.url) { app in
                        Button(app.name) {
                            shortcut.wrappedValue.action = .launchApp(bundleIdentifier: app.bundleIdentifier, appName: app.name)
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

    private func iconName(for corner: ContentViewModel.CornerType) -> String {
        switch corner {
        case .topLeft: return "arrow.down.right"
        case .topRight: return "arrow.down.left"
        case .bottomLeft: return "arrow.up.right"
        case .bottomRight: return "arrow.up.left"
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
