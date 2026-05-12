import SwiftUI
import AppKit

struct WorkflowsView: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            mainContent
            
            if viewModel.isAddingWorkflow {
                AddWorkflowOverlay(viewModel: viewModel)
            }
        }
    }
    
    private var mainContent: some View {
        VStack(spacing: 12) {
            header
            
            if let feedback = viewModel.workflowFeedback {
                feedbackBanner(feedback)
            }
            
            actionBar
            
            if viewModel.workflows.isEmpty {
                emptyState
            } else {
                workflowList
            }
            
            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
        .padding(.bottom, 50)
        .animation(.easeInOut(duration: 0.3), value: viewModel.workflowFeedback)
    }

    private var header: some View {
        Text("Workflows")
            .font(.system(size: 24, weight: .semibold, design: .rounded))
            .padding(.horizontal, 18).padding(.vertical, 8)
            .liquidGlassCapsule()
    }

    private func feedbackBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            if text.starts(with: "✓") {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.green)
            } else {
                ProgressView()
                    .controlSize(.small)
            }
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .liquidGlassCapsule()
        .transition(.opacity)
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Text("\(viewModel.workflows.count) workflow\(viewModel.workflows.count == 1 ? "" : "s")")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Button {
                viewModel.newWorkflowName = ""
                viewModel.newWorkflowSteps = []
                viewModel.newWorkflowTriggerValue = ""
                viewModel.isAddingWorkflow = true
            } label: {
                Label("New Workflow", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "rectangle.stack.badge.plus")
                .font(.system(size: 40, weight: .light))
                .foregroundColor(.secondary.opacity(0.5))
            Text("No Workflows Yet")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundColor(.secondary)
            Text("Create multi-step automations like\n\"Open Safari → Open Google Docs\"")
                .font(.system(size: 13, design: .rounded))
                .foregroundColor(.secondary.opacity(0.7))
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(24)
    }

    private var workflowList: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(viewModel.workflows) { workflow in
                    WorkflowRow(workflow: workflow, viewModel: viewModel, expandedWorkflow: $viewModel.expandedWorkflowID)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

// MARK: - Workflow Row

struct WorkflowRow: View {
    let workflow: Workflow
    @ObservedObject var viewModel: ContentViewModel
    @Binding var expandedWorkflow: UUID?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                triggerIcon
                infoSection
                Spacer()
                badgesAndControls
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            
            if expandedWorkflow == workflow.id {
                stepsSection
            }
        }
        .liquidGlassRounded(cornerRadius: 14)
        .opacity(workflow.isEnabled ? 1.0 : 0.5)
    }
    
    private var triggerIcon: some View {
        Image(systemName: workflow.trigger.type.iconName)
            .font(.system(size: 16, weight: .semibold))
            .frame(width: 32, height: 32)
            .background(Color.accentColor.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 7))
    }
    
    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(workflow.name)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
            HStack(spacing: 4) {
                Image(systemName: workflow.trigger.type.iconName).font(.system(size: 9))
                Text(workflow.trigger.displayName).font(.system(size: 11, design: .monospaced))
            }
            .foregroundColor(.secondary)
        }
    }
    
    private var badgesAndControls: some View {
        HStack(spacing: 12) {
            Text("\(workflow.steps.count) step\(workflow.steps.count == 1 ? "" : "s")")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Color.secondary.opacity(0.15)).clipShape(Capsule())

            Button { viewModel.executeWorkflow(workflow) } label: { Image(systemName: "play.fill").font(.system(size: 11)) }
                .buttonStyle(.plain).foregroundColor(.green).disabled(viewModel.isRunningWorkflow)

            Toggle("", isOn: Binding(get: { workflow.isEnabled }, set: { _ in viewModel.toggleWorkflow(workflow) }))
                .toggleStyle(.switch).labelsHidden()

            Button(role: .destructive) { viewModel.removeWorkflow(workflow) } label: { Image(systemName: "trash").font(.system(size: 12)) }
                .buttonStyle(.plain).foregroundColor(.red.opacity(0.7))
            
            Button { withAnimation { expandedWorkflow = expandedWorkflow == workflow.id ? nil : workflow.id } } label: {
                Image(systemName: expandedWorkflow == workflow.id ? "chevron.up" : "chevron.down").font(.system(size: 11, weight: .bold))
            }
            .buttonStyle(.plain).foregroundColor(.secondary)
        }
    }
    
    private var stepsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider().padding(.horizontal, 14)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(workflow.steps.enumerated()), id: \.element.id) { index, step in
                    HStack(spacing: 8) {
                        Text("\(index + 1)").font(.system(size: 10, weight: .bold, design: .monospaced)).frame(width: 20, height: 20).background(Color.accentColor.opacity(0.2)).clipShape(Circle())
                        Image(systemName: step.type.iconName).font(.system(size: 11)).foregroundColor(.secondary)
                        Text(step.displayLabel).font(.system(size: 12, design: .rounded)).lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 10)
        }
    }
}

// MARK: - Add Workflow Overlay

struct AddWorkflowOverlay: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture { viewModel.isAddingWorkflow = false }
            
            content
                .frame(width: 420)
                .frame(height: 560)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
        .transition(.opacity)
        .sheet(isPresented: $viewModel.isAddingWorkflowStep) { AddStepSheet(viewModel: viewModel) }
    }
    
    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "rectangle.stack.badge.plus").font(.system(size: 28)).foregroundColor(.accentColor)
                Text("New Workflow").font(.system(size: 22, weight: .bold, design: .rounded))

                nameField
                Divider().padding(.horizontal, 16)
                stepsList
                Divider().padding(.horizontal, 16)
                triggerSection
                
                HStack(spacing: 12) {
                    Button("Cancel") { viewModel.isAddingWorkflow = false }.buttonStyle(.bordered)
                    Button("Create Workflow") { viewModel.confirmAddWorkflow() }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.newWorkflowName.isEmpty || viewModel.newWorkflowSteps.isEmpty || viewModel.newWorkflowTriggerValue.isEmpty)
                }
            }
            .padding(24)
        }
    }
    
    private var nameField: some View {
        HStack {
            Text("Name:").font(.system(size: 14, weight: .medium))
            TextField("e.g. Open Google Doc", text: $viewModel.newWorkflowName).textFieldStyle(.roundedBorder)
        }
        .padding(.horizontal, 16)
    }
    
    private var stepsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Steps (\(viewModel.newWorkflowSteps.count))").font(.system(size: 14, weight: .bold, design: .rounded))
            
            ForEach(Array(viewModel.newWorkflowSteps.enumerated()), id: \.element.id) { index, step in
                HStack(spacing: 8) {
                    Text("\(index + 1).").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundColor(.secondary)
                    Image(systemName: step.type.iconName).font(.system(size: 11)).foregroundColor(.accentColor)
                    Text(step.displayLabel).font(.system(size: 12, design: .rounded)).lineLimit(1)
                    Spacer()
                    Button { viewModel.removeWorkflowStep(at: index) } label: { Image(systemName: "xmark.circle.fill").font(.system(size: 13)).foregroundColor(.red.opacity(0.6)) }
                        .buttonStyle(.plain)
                }
                .padding(8).background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
            
            Button {
                viewModel.newStepType = .launchApp
                viewModel.newStepValue = ""
                viewModel.isAddingWorkflowStep = true
            } label: { Label("Add Step", systemImage: "plus.circle").font(.system(size: 13, weight: .medium)) }.buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
    }
    
    private var triggerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trigger").font(.system(size: 14, weight: .bold, design: .rounded))
            Picker("Type", selection: $viewModel.newWorkflowTriggerType) {
                ForEach(WorkflowTriggerType.allCases) { type in Label(type.rawValue, systemImage: type.iconName).tag(type) }
            }.pickerStyle(.segmented)
            
            triggerValueInput
        }
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private var triggerValueInput: some View {
        switch viewModel.newWorkflowTriggerType {
        case .forceKey:
            HStack {
                Text("Key:").font(.system(size: 13, weight: .medium))
                TextField("e.g. W", text: $viewModel.newWorkflowTriggerValue).textFieldStyle(.roundedBorder).frame(width: 60)
            }
        case .corner:
            Picker("Corner", selection: $viewModel.newWorkflowTriggerValue) {
                Text("Top Left").tag("TOPLEFT"); Text("Top Right").tag("TOPRIGHT"); Text("Bottom Left").tag("BOTTOMLEFT"); Text("Bottom Right").tag("BOTTOMRIGHT")
            }
            .onAppear { if viewModel.newWorkflowTriggerValue.isEmpty { viewModel.newWorkflowTriggerValue = "TOPLEFT" } }
        case .gesture:
            HStack {
                Text("Gesture name:").font(.system(size: 13, weight: .medium))
                TextField("e.g. Circle", text: $viewModel.newWorkflowTriggerValue).textFieldStyle(.roundedBorder)
            }
        }
    }
}

// MARK: - Add Step Sheet

struct AddStepSheet: View {
    @ObservedObject var viewModel: ContentViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("Add Step").font(.system(size: 20, weight: .bold, design: .rounded))
            
            Picker("Step Type", selection: $viewModel.newStepType) {
                ForEach(WorkflowStepType.allCases) { type in Label(type.rawValue, systemImage: type.iconName).tag(type) }
            }.pickerStyle(.menu)

            stepValueInput

            HStack(spacing: 12) {
                Button("Cancel") { dismiss() }.buttonStyle(.bordered)
                Button("Add") { viewModel.addWorkflowStep(); dismiss() }.buttonStyle(.borderedProminent)
            }
        }
        .padding(24).frame(width: 380, height: 280)
    }
    
    @ViewBuilder
    private var stepValueInput: some View {
        switch viewModel.newStepType {
        case .launchApp:
            Picker("Application", selection: $viewModel.newStepAppIndex) {
                ForEach(viewModel.installedApps.indices, id: \.self) { i in Text(viewModel.installedApps[i].name).tag(i) }
            }.frame(width: 280)
        case .openURL:
            TextField("URL (e.g. https://docs.google.com)", text: $viewModel.newStepValue).textFieldStyle(.roundedBorder).frame(width: 280)
        case .runAppleScript:
            TextEditor(text: $viewModel.newStepValue).font(.system(size: 12, design: .monospaced)).frame(width: 280, height: 80).border(Color.secondary.opacity(0.3))
        case .runMacShortcut:
            Picker("Shortcut", selection: $viewModel.newStepShortcutIndex) {
                ForEach(viewModel.availableMacShortcuts.indices, id: \.self) { i in Text(viewModel.availableMacShortcuts[i]).tag(i) }
            }.frame(width: 280)
        case .pasteText:
            TextField("Text to paste", text: $viewModel.newStepValue).textFieldStyle(.roundedBorder).frame(width: 280)
        case .delay:
            HStack {
                Text("Delay:"); TextField("Seconds", text: $viewModel.newStepDelaySeconds).textFieldStyle(.roundedBorder).frame(width: 80); Text("seconds")
            }
        }
    }
}
