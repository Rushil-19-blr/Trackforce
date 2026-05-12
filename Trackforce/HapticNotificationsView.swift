import SwiftUI
import AppKit

struct HapticNotificationsView: View {
    @ObservedObject var viewModel: ContentViewModel
    @State private var showingSettingsGuide = false
    @State private var showingAXGuide = false

    var body: some View {
        ZStack {
            VStack(spacing: 10) {
                header
                
                if let feedback = viewModel.shortcutFeedback, feedback.starts(with: "Haptic") {
                    feedbackBanner(feedback)
                }
                
                notificationsList
                
                Spacer(minLength: 0)
                killSwitchHint
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
            .padding(.bottom, 50)
            .animation(.easeInOut(duration: 0.3), value: viewModel.shortcutFeedback)
                
            if viewModel.isAddingHapticNotification {
                AddHapticNotificationOverlay(viewModel: viewModel)
            }
        }
        .alert("How to Disable Notification Sounds", isPresented: $showingSettingsGuide) {
            Button("Open Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                    NSWorkspace.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("In the Settings window, scroll down and click on your specific application in the list. Then, toggle OFF 'Play sound for notification'. This allows our haptics to replace the sound.")
        }
        .alert("Accessibility Permissions", isPresented: $showingAXGuide) {
            Button("Open Privacy Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("To monitor notifications, this app needs Accessibility access. Click the toggle next to our app to enable it.")
        }
    }

    private var header: some View {
        ZStack {
            Text("Haptic Notifications")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .padding(.horizontal, 18).padding(.vertical, 8)
                .liquidGlassCapsule()
                
            HStack {
                Spacer()
                Button { viewModel.isAddingHapticNotification = true } label: {
                    Label("Add App", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        }
    }

    private var instructions: some View {
        VStack(spacing: 8) {
            Text("Intercept notifications and play custom trackpad haptic patterns.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.secondary)
            
            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.yellow)
                    Text("Note: macOS prevents apps from silencing notifications automatically. You must disable sounds for these apps in System Settings > Notifications.")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                Button("Open Notification Settings") {
                    showingSettingsGuide = true
                }
                .buttonStyle(.link)
                .font(.system(size: 11, weight: .bold))
            }
            .padding(.top, 4)
        }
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

    private var notificationsList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach($viewModel.hapticNotifications) { $notification in
                    notificationRow(notification: $notification)
                }
            }.padding(.horizontal, 16)
        }
    }

    private func notificationRow(notification: Binding<ContentViewModel.HapticNotification>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 20))
                .foregroundColor(.accentColor)
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(notification.wrappedValue.appName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                
                Text("Pattern: \(notification.wrappedValue.pattern)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.secondary)
            }

            Spacer()
            
            HStack(spacing: 16) {
                Button {
                    viewModel.playHapticPattern(notification.wrappedValue.pattern)
                } label: {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                Button {
                    viewModel.removeHapticNotification(notification.wrappedValue)
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.red.opacity(0.7))
                }
                .buttonStyle(.plain)

                Toggle("", isOn: notification.isEnabled).toggleStyle(.switch).labelsHidden()
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassRounded(cornerRadius: 14)
        .opacity(notification.wrappedValue.isEnabled ? 1.0 : 0.5)
    }

    private var killSwitchHint: some View {
        VStack(spacing: 12) {
            if !viewModel.accessibilityGranted {
                Button { showingAXGuide = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11)).foregroundColor(.orange)
                        Text("Accessibility permissions needed to intercept notifications.")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .liquidGlassRounded(cornerRadius: 10)
                }
                .buttonStyle(.plain)
            }
            
            HStack(spacing: 16) {
                Button { showingSettingsGuide = true } label: {
                    Label("Setup Guide", systemImage: "questionmark.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
                
                if let feedback = viewModel.shortcutFeedback, feedback.starts(with: "Haptic") {
                    Text(feedback)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.green)
                        .transition(.opacity)
                }
            }
        }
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

// MARK: - Add Notification Overlay

struct AddHapticNotificationOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture { viewModel.isAddingHapticNotification = false }
            VStack(spacing: 16) {
                Image(systemName: "bell.and.waves.left.and.right.fill")
                    .font(.system(size: 28)).foregroundColor(.accentColor)
                Text("New Haptic Notification")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                
                Text("Select an app and set a haptic pattern (e.g. 123 123).")
                    .font(.system(size: 13, design: .rounded)).foregroundColor(.secondary)

                VStack(spacing: 12) {
                    Picker("Application", selection: $viewModel.newHapticAppIndex) {
                        ForEach(viewModel.installedApps.indices, id: \.self) { i in
                            Text(viewModel.installedApps[i].name).tag(i)
                        }
                    }.frame(width: 260)
                    
                    HStack {
                        Text("Pattern:").font(.system(size: 14, weight: .medium))
                        TextField("e.g. 1 2 3", text: $viewModel.newHapticPattern)
                            .textFieldStyle(.roundedBorder).frame(width: 180)
                    }
                    Text("1 = Light, 2 = Medium, 3 = Heavy, Space = Pause")
                        .font(.system(size: 10)).foregroundColor(.secondary)
                }
                .padding(.vertical, 10)

                HStack(spacing: 12) {
                    Button("Cancel") { viewModel.isAddingHapticNotification = false }
                        .buttonStyle(.bordered)
                    
                    Button("Test") { viewModel.playHapticPattern(viewModel.newHapticPattern) }
                        .buttonStyle(.bordered)
                        .disabled(viewModel.newHapticPattern.isEmpty)
                        
                    Button("Save") { viewModel.confirmAddHapticNotification() }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.newHapticPattern.isEmpty)
                }
            }
            .padding(30)
            .background(Color(NSColor.windowBackgroundColor))
            .cornerRadius(20)
            .shadow(radius: 20)
        }
    }
}
