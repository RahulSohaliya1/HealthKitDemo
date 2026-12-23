import SwiftUI

struct ProgressBarView: View {
    let title: String
    let current: Int
    let goal: Int
    let color: Color
    let showPercentage: Bool
    let animated: Bool
    
    init(title: String, current: Int, goal: Int, color: Color, showPercentage: Bool = true, animated: Bool = true) {
        self.title = title
        self.current = current
        self.goal = goal
        self.color = color
        self.showPercentage = showPercentage
        self.animated = animated
    }
    
    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(current) / Double(goal), 1.0)
    }
    
    private var percentage: Int {
        Int(progress * 100)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if showPercentage {
                    Text("\(percentage)%")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(color)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)
                    
                    // Progress fill
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.8), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * (animated ? progress : 0), height: 8)
                        .animation(.easeInOut(duration: 1.0), value: progress)
                    
                    // Glow effect when goal is achieved
                    if progress >= 1.0 {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(color.opacity(0.3))
                            .frame(height: 8)
                            .blur(radius: 2)
                            .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: progress)
                    }
                }
            }
            .frame(height: 8)
            
            HStack {
                Text("\(current)")
                    .font(.caption2)
                    .foregroundColor(.primary)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text("\(goal)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct ProgressRingData {
    let progress: Double
    let color: Color
    let title: String
    
    init(progress: Double, color: Color, title: String) {
        self.progress = min(max(progress, 0), 1.0) // Clamp between 0 and 1
        self.color = color
        self.title = title
    }
}

struct AnimatedProgressBar: View {
    let progress: Double
    let color: Color
    let height: CGFloat
    let cornerRadius: CGFloat
    let showGlow: Bool
    
    @State private var animatedProgress: Double = 0
    
    init(progress: Double, color: Color, height: CGFloat = 8, cornerRadius: CGFloat = 4, showGlow: Bool = false) {
        self.progress = progress
        self.color = color
        self.height = height
        self.cornerRadius = cornerRadius
        self.showGlow = showGlow
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(.systemGray5))
                    .frame(height: height)
                
                // Progress fill
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.7), color],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geometry.size.width * animatedProgress, height: height)
                
                // Glow effect
                if showGlow && animatedProgress > 0 {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(color.opacity(0.3))
                        .frame(width: geometry.size.width * animatedProgress, height: height)
                        .blur(radius: 3)
                }
                
                // Shimmer effect for loading
                if animatedProgress < progress {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [Color.clear, Color.white.opacity(0.3), Color.clear],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 30, height: height)
                        .offset(x: geometry.size.width * animatedProgress - 15)
                        .animation(.linear(duration: 0.5).repeatForever(autoreverses: false), value: animatedProgress)
                }
            }
        }
        .frame(height: height)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { _, newProgress in
            withAnimation(.easeInOut(duration: 0.5)) {
                animatedProgress = newProgress
            }
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 30) {
        VStack(spacing: 16) {
            Text("Progress Bars")
                .font(.headline)
            
            ProgressBarView(title: "Daily Steps", current: 7500, goal: 10000, color: .blue)
            ProgressBarView(title: "Weekly Goal", current: 45000, goal: 70000, color: .green)
            ProgressBarView(title: "Active Energy", current: 320, goal: 400, color: .orange)
        }
        .padding()
        
        VStack(spacing: 16) {
            Text("Progress Rings")
                .font(.headline)
            
            HStack(spacing: 30) {
                ProgressRingView(
                    progress: 0.75,
                    title: "Steps",
                    subtitle: "75%",
                    color: .blue,
                    size: 100
                )
                
                ProgressRingView(
                    progress: 1.0,
                    title: "Goal",
                    subtitle: "Done!",
                    color: .green,
                    size: 100
                )
            }
        }
        .padding()
        
        VStack(spacing: 16) {
            Text("Multi-Ring Progress")
                .font(.headline)
            
            MultiProgressRingView(
                rings: [
                    ProgressRingData(progress: 0.8, color: .red, title: "Move"),
                    ProgressRingData(progress: 0.6, color: .green, title: "Exercise"),
                    ProgressRingData(progress: 0.9, color: .blue, title: "Stand")
                ],
                size: 120
            )
        }
        .padding()
        
        Spacer()
    }
    .padding()
}
