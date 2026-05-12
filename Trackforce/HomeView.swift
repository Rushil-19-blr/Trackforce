import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: ContentViewModel
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        VStack(spacing: 24) {
            header
            
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    HomeCard(title: "Shortcuts", 
                             subtitle: "Force Key Commands", 
                             icon: "command.circle.fill", 
                             color: .blue, 
                             tag: 1, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Corners", 
                             subtitle: "Trackpad Hotspots", 
                             icon: "rectangle.inset.topleft.filled", 
                             color: .orange, 
                             tag: 2, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Gestures", 
                             subtitle: "Custom Unistrokes", 
                             icon: "scribble.variable", 
                             color: .purple, 
                             tag: 3, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Workflows", 
                             subtitle: "Multi-step Automations", 
                             icon: "rectangle.stack.fill", 
                             color: .green, 
                             tag: 7, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Native", 
                             subtitle: "System Shortcuts", 
                             icon: "square.2.layers.3d.bottom.filled", 
                             color: .cyan, 
                             tag: 8, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Shortcuts Assistant", 
                             subtitle: "Gemini AI Helper", 
                             icon: "sparkles", 
                             color: .pink, 
                             tag: 9, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Haptics", 
                             subtitle: "App Notifications", 
                             icon: "bell.and.waves.left.and.right.fill", 
                             color: .yellow, 
                             tag: 4, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Accurate", 
                             subtitle: "Pressure Gauge", 
                             icon: "scalemass.fill", 
                             color: .red, 
                             tag: 5, 
                             viewModel: viewModel)
                    
                    HomeCard(title: "Visualise", 
                             subtitle: "Live Touch Stream", 
                             icon: "waveform.path.ecg", 
                             color: .mint, 
                             tag: 6, 
                             viewModel: viewModel)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 60)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.05))
                    .frame(width: 400, height: 400)
                    .blur(radius: 100)
                    .offset(x: -200, y: -200)
                
                Circle()
                    .fill(Color.purple.opacity(0.05))
                    .frame(width: 400, height: 400)
                    .blur(radius: 100)
                    .offset(x: 200, y: 200)
            }
        )
    }
    
    private var header: some View {
        VStack(spacing: 8) {
            Text("TrackForce")
                .font(.system(size: 32, weight: .bold, design: .rounded))
            
            Text("Pro Force Touch & Automation Utility")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
    }
}

struct HomeCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let tag: Int
    @ObservedObject var viewModel: ContentViewModel
    @State private var isHovering = false
    
    var body: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                viewModel.selectedMainTab = tag
            }
        } label: {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 60, height: 60)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                
                VStack(spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .padding(.horizontal, 12)
            .liquidGlassRounded(cornerRadius: 20)
            .scaleEffect(isHovering ? 1.03 : 1.0)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isHovering ? color.opacity(0.3) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovering = hovering
            }
        }
    }
}
