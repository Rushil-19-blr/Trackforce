import SwiftUI
import AppKit

struct NativeShortcutsView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                header
                instructions
                actionBar
                
                if viewModel.availableMacShortcuts.isEmpty {
                    emptyState
                } else {
                    shortcutsList
                }
                
                if !viewModel.nativeShortcutBindings.isEmpty {
                    Divider().padding(.horizontal, 20)
                    bindingsSection
                }
                
                Spacer(minLength: 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(16)
            .padding(.bottom, 50)

            if viewModel.isAssigningNativeShortcut {
                AssignNativeShortcutOverlay(viewModel: viewModel)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.2.layers.3d.bottom.filled")
                .font(.system(size: 16, weight: .medium))
            Text("Native Shortcuts")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 18).padding(.vertical, 8)
        .liquidGlassCapsule()
    }

    private var instructions: some View {
        Text("Run shortcuts from the macOS Shortcuts app, or assign them to Force Touch triggers.")
            .font(.system(size: 13, design: .rounded))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Text("\(viewModel.availableMacShortcuts.count) shortcut\(viewModel.availableMacShortcuts.count == 1 ? "" : "s") found")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Button {
                viewModel.loadMacShortcuts()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            
            Button {
                viewModel.isAssigningNativeShortcut = true
            } label: {
                Label("Assign Trigger", systemImage: "bolt.circle.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(viewModel.availableMacShortcuts.isEmpty)
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "square.dashed")
                .font(.system(size: 40, weight: .light))
                .foregroundColor(.secondary.opacity(0.5))
            Text("No Shortcuts Found")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
            Text("Create shortcuts in the macOS Shortcuts app,\nthen come back here to assign triggers.")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.secondary.opacity(0.7))
                .multilineTextAlignment(.center)
            
            Button("Open Shortcuts App") {
                NSWorkspace.shared.open(URL(string: "shortcuts://")!)
            }
            .buttonStyle(.bordered)
            
            Spacer()
        }
        .padding(24)
    }

    private var shortcutsList: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach(viewModel.availableMacShortcuts.indices, id: \.self) { index in
                    shortcutRow(viewModel.availableMacShortcuts[index], index: index)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func shortcutRow(_ name: String, index: Int) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "square.2.layers.3d.bottom.filled")
                .font(.system(size: 16))
                .foregroundColor(.accentColor)
                .frame(width: 32, height: 32)
                .background(Color.accentColor.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 7))

            Text(name)
                .font(.system(size: 14, weight: .semibold, design: .rounded))

            Spacer()
            
            // Show if this shortcut has a binding
            if let binding = viewModel.nativeShortcutBindings.first(where: { $0.shortcutName == name }) {
                HStack(spacing: 4) {
                    Image(systemName: binding.trigger.type.iconName)
                        .font(.system(size: 9))
                    Text(binding.trigger.displayName)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Color.green.opacity(0.15))
                .foregroundColor(.green)
                .clipShape(Capsule())
            }

            Button {
                viewModel.runMacShortcut(name: name)
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 11))
            }
            .buttonStyle(.plain)
            .foregroundColor(.green)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassRounded(cornerRadius: 14)
    }
    
    // MARK: - Active Bindings Section
    
    private var bindingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Active Trigger Bindings")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.secondary)
                .padding(.horizontal, 20)
            
            ForEach(viewModel.nativeShortcutBindings) { binding in
                bindingRow(binding)
            }
        }
        .padding(.horizontal, 16)
    }
    
    private func bindingRow(_ binding: NativeShortcutBinding) -> some View {
        HStack(spacing: 12) {
            Image(systemName: binding.trigger.type.iconName)
                .font(.system(size: 14))
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(binding.shortcutName)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(binding.trigger.displayName)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Toggle("", isOn: Binding(
                get: { binding.isEnabled },
                set: { _ in viewModel.toggleNativeShortcutBinding(binding) }
            )).toggleStyle(.switch).labelsHidden()
            
            Button(role: .destructive) {
                viewModel.removeNativeShortcutBinding(binding)
            } label: {
                Image(systemName: "trash").font(.system(size: 12))
            }
            .buttonStyle(.plain)
            .foregroundColor(.red.opacity(0.7))
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .liquidGlassRounded(cornerRadius: 12)
        .opacity(binding.isEnabled ? 1.0 : 0.5)
    }
}

// MARK: - Assign Native Shortcut Overlay

struct AssignNativeShortcutOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture { viewModel.isAssigningNativeShortcut = false }
            
            VStack(spacing: 16) {
                Image(systemName: "bolt.circle.fill")
                    .font(.system(size: 28)).foregroundColor(.accentColor)
                Text("Assign Trigger")
                    .font(.system(size: 22, weight: .bold, design: .rounded))

                // Shortcut picker
                Picker("Shortcut", selection: $viewModel.selectedNativeShortcutIndex) {
                    ForEach(viewModel.availableMacShortcuts.indices, id: \.self) { i in
                        Text(viewModel.availableMacShortcuts[i]).tag(i)
                    }
                }
                .frame(width: 260)

                // Trigger type
                Picker("Trigger Type", selection: $viewModel.nativeBindingTriggerType) {
                    ForEach(WorkflowTriggerType.allCases) { type in
                        Label(type.rawValue, systemImage: type.iconName).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)

                // Trigger value
                triggerValueInput

                HStack(spacing: 12) {
                    Button("Cancel") { viewModel.isAssigningNativeShortcut = false }
                        .buttonStyle(.bordered)
                    Button("Assign") { viewModel.confirmAssignNativeShortcut() }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.nativeBindingTriggerValue.isEmpty)
                }
            }
            .padding(30)
            .frame(width: 380)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
        .transition(.opacity)
    }
    
    @ViewBuilder
    private var triggerValueInput: some View {
        switch viewModel.nativeBindingTriggerType {
        case .forceKey:
            HStack {
                Text("Key:").font(.system(size: 13, weight: .medium))
                TextField("e.g. N", text: $viewModel.nativeBindingTriggerValue)
                    .textFieldStyle(.roundedBorder).frame(width: 60)
            }
        case .corner:
            Picker("Corner", selection: $viewModel.nativeBindingTriggerValue) {
                Text("Top Left").tag("TOPLEFT")
                Text("Top Right").tag("TOPRIGHT")
                Text("Bottom Left").tag("BOTTOMLEFT")
                Text("Bottom Right").tag("BOTTOMRIGHT")
            }
            .onAppear {
                if viewModel.nativeBindingTriggerValue.isEmpty { viewModel.nativeBindingTriggerValue = "TOPLEFT" }
            }
        case .gesture:
            HStack {
                Text("Gesture name:").font(.system(size: 13, weight: .medium))
                TextField("e.g. Circle", text: $viewModel.nativeBindingTriggerValue)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }
}
