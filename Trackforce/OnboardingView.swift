import SwiftUI
import AppKit

struct OnboardingView: View {
    @ObservedObject var viewModel: ContentViewModel
    @State private var currentStep: Int = 0
    @State private var pulseAnimation = false

    private let totalSteps = 4

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.accentColor)
                        .frame(width: geo.size.width * CGFloat(currentStep + 1) / CGFloat(totalSteps), height: 6)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: currentStep)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 40)
            .padding(.top, 24)

            Spacer(minLength: 16)

            // Step content
            Group {
                switch currentStep {
                case 0: welcomeStep
                case 1: accessibilityStep
                case 2: inputMonitoringStep
                case 3: allSetStep
                default: EmptyView()
                }
            }
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: currentStep)

            Spacer(minLength: 16)

            // Navigation
            HStack(spacing: 16) {
                if currentStep > 0 && currentStep < totalSteps - 1 {
                    Button("Back") { withAnimation { currentStep -= 1 } }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                }

                Spacer()

                if currentStep < totalSteps - 1 {
                    Button(currentStep == 0 ? "Get Started" : "Next") {
                        withAnimation { currentStep += 1 }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else {
                    Button("Launch TrackForce") {
                        viewModel.hasCompletedOnboarding = true
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 30)
        }
        .frame(width: 520, height: 480)
    }

    // MARK: - Step 0: Welcome

    private var welcomeStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 56))
                .foregroundColor(.accentColor)
                .scaleEffect(pulseAnimation ? 1.08 : 1.0)
                .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: pulseAnimation)
                .onAppear { pulseAnimation = true }

            Text("Welcome to TrackForce")
                .font(.system(size: 28, weight: .bold, design: .rounded))

            Text("Turn your trackpad into a powerful input device with force-touch shortcuts, gesture recognition, corner actions, and haptic feedback.")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            VStack(alignment: .leading, spacing: 10) {
                featureRow(icon: "command.circle.fill", title: "Force Shortcuts", desc: "Launch apps with a force press + key")
                featureRow(icon: "rectangle.inset.topleft.filled", title: "Corner Actions", desc: "Swipe from trackpad corners to trigger actions")
                featureRow(icon: "scribble.variable", title: "Gesture Recognition", desc: "Draw shapes to launch apps or paste text")
                featureRow(icon: "bell.and.waves.left.and.right.fill", title: "Haptic Notifications", desc: "Feel notifications through your trackpad")
            }
            .padding(.horizontal, 40)
            .padding(.top, 8)
        }
    }

    // MARK: - Step 1: Accessibility

    private var accessibilityStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 48))
                .foregroundColor(.blue)

            Text("Accessibility Access")
                .font(.system(size: 24, weight: .bold, design: .rounded))

            permissionStatusBadge(granted: viewModel.accessibilityGranted)

            Text("TrackForce needs Accessibility access to monitor your trackpad input globally and intercept notifications. Without this, shortcuts and gestures won't work outside the app.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            VStack(spacing: 8) {
                Button("Open Accessibility Settings") {
                    let options = ["AXTrustedCheckOptionPrompt": true]
                    AXIsProcessTrustedWithOptions(options as CFDictionary)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Refresh Status") {
                    viewModel.checkPermissions()
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }

            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Text("After enabling, click \"Refresh Status\" above.")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Step 2: Input Monitoring

    private var inputMonitoringStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "hand.raised.fingers.spread.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)

            Text("Input Monitoring")
                .font(.system(size: 24, weight: .bold, design: .rounded))

            permissionStatusBadge(granted: viewModel.inputMonitoringGranted)

            Text("Input Monitoring allows TrackForce to read pressure data from your trackpad. This is essential for all force-touch features to function.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            VStack(spacing: 8) {
                Button("Open Input Monitoring Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Refresh Status") {
                    viewModel.checkPermissions()
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }

            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Text("Find \"TrackForce\" in the list and toggle it ON, then click Refresh.")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Step 3: All Set

    private var allSetStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundColor(.green)
                .scaleEffect(pulseAnimation ? 1.08 : 1.0)

            Text("You're All Set!")
                .font(.system(size: 28, weight: .bold, design: .rounded))

            Text("TrackForce is ready to use. It will run silently in your menu bar and monitor your trackpad for shortcuts, gestures, and haptic alerts.")
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            VStack(alignment: .leading, spacing: 10) {
                statusRow(title: "Accessibility", granted: viewModel.accessibilityGranted)
                statusRow(title: "Input Monitoring", granted: viewModel.inputMonitoringGranted)
            }
            .padding(20)
            .liquidGlassRounded(cornerRadius: 16)
            .padding(.horizontal, 60)

            Toggle("Launch TrackForce at Login", isOn: $viewModel.isLaunchAtLoginEnabled)
                .toggleStyle(.switch)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .padding(.horizontal, 70)
                .padding(.top, 8)

            HStack(spacing: 6) {
                Image(systemName: "menubar.arrow.down.rectangle")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Text("Look for the hand icon in your menu bar to control TrackForce anytime.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Helpers

    private func featureRow(icon: String, title: String, desc: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(desc)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundColor(.secondary)
            }
        }
    }

    private func permissionStatusBadge(granted: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: granted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(granted ? .green : .red)
            Text(granted ? "Granted" : "Not Granted")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(granted ? .green : .red)
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .liquidGlassRounded(cornerRadius: 10)
    }

    private func statusRow(title: String, granted: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundColor(granted ? .green : .orange)
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
            Spacer()
            Text(granted ? "Enabled" : "Needs Setup")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(granted ? .green : .orange)
        }
    }
}
