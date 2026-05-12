import SwiftUI

struct TrackForceAIView: View {
    @ObservedObject var viewModel: ContentViewModel
    @State private var prompt: String = ""

    var body: some View {
        VStack(spacing: 0) {
            header
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(viewModel.aiChatHistory) { message in
                            chatBubble(message)
                        }
                        if viewModel.isThinkingAI {
                            thinkingBubble
                        }
                    }
                    .padding()
                }
                .onChange(of: viewModel.aiChatHistory.count) { _ in
                    if let last = viewModel.aiChatHistory.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            // Applied Shortcut Feedback
            if let applied = viewModel.lastAIAppliedShortcut {
                appliedShortcutBanner(applied)
            }
            
            inputArea
        }
    }

    private var thinkingBubble: some View {
        HStack {
            HStack(spacing: 4) {
                Circle().frame(width: 6, height: 6).opacity(0.4)
                Circle().frame(width: 6, height: 6).opacity(0.6)
                Circle().frame(width: 6, height: 6).opacity(0.8)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.secondary.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            Spacer()
        }
        .padding(.horizontal)
    }

    private func appliedShortcutBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.accentColor)
            Text(text)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
            Spacer()
            Button {
                viewModel.lastAIAppliedShortcut = nil
            } label: {
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color.green.opacity(0.15))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .onTapGesture {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                viewModel.selectedMainTab = 7 // Workflows Tab
                viewModel.expandedWorkflowID = viewModel.lastAIWorkflowID
            }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .medium))
            Text("Shortcuts Assistant")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
        }
        .padding(.horizontal, 18).padding(.vertical, 8)
        .liquidGlassCapsule()
        .padding(.top, 16)
    }

    private func chatBubble(_ message: AIChatMessage) -> some View {
        HStack {
            if message.isUser { Spacer() }
            Text(message.text)
                .font(.system(size: 14, design: .rounded))
                .foregroundColor(message.isUser ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(message.isUser ? Color.accentColor : Color.secondary.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: message.isUser ? Color.accentColor.opacity(0.3) : .clear, radius: 4, y: 2)
            if !message.isUser { Spacer() }
        }
    }

    private var inputArea: some View {
        HStack(spacing: 12) {
            TextField("Ask me to create a shortcut or workflow...", text: $prompt)
                .textFieldStyle(PlainTextFieldStyle())
                .font(.system(size: 15, design: .rounded))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .onSubmit(submitPrompt)
                .disabled(viewModel.isThinkingAI)
            
            Button(action: submitPrompt) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(prompt.isEmpty ? .secondary.opacity(0.5) : .accentColor)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(prompt.isEmpty || viewModel.isThinkingAI)
        }
        .padding(16)
        .background(.ultraThinMaterial)
    }

    private func submitPrompt() {
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let userText = prompt
        prompt = ""
        
        viewModel.aiChatHistory.append(AIChatMessage(text: userText, isUser: true))
        
        Task {
            let response = await viewModel.processAIRequest(userText)
            await MainActor.run {
                viewModel.aiChatHistory.append(AIChatMessage(text: response, isUser: false))
            }
        }
    }
}
