import SwiftUI

struct StepCounterView: View {
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var showingManualEntry = false
    @State private var manualSteps = ""
    @State private var animateProgress = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Main step counter
                    stepCounterSection
                    
                    // Progress visualization
                    progressVisualizationSection
                    
                    // Goal information
                    goalInformationSection
                    
                    // Manual entry section
                    manualEntrySection
                    
                    // Today's milestones
                    milestonesSection
                }
                .padding()
            }
            .navigationTitle("Step Counter")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Steps") {
                        showingManualEntry = true
                    }
                }
            }
            .sheet(isPresented: $showingManualEntry) {
                ManualStepEntryView()
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.0)) {
                    animateProgress = true
                }
            }
        }
    }
    
    // MARK: - Step Counter Section
    private var stepCounterSection: some View {
        VStack(spacing: 16) {
            // Large step count display
            VStack(spacing: 8) {
                Text("\(healthViewModel.currentSteps)")
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .contentTransition(.numericText())
                
                Text("steps today")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }
            
            // Progress ring
            ZStack {
                ProgressRingView(
                    progress: animateProgress ? healthViewModel.dailyProgress : 0,
                    title: "",
                    subtitle: "",
                    color: progressColor,
                    size: 200,
                    lineWidth: 12
                )
                
                VStack(spacing: 4) {
                    Text("\(Int(healthViewModel.progressPercentage))%")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("of daily goal")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Goal status
            HStack {
                Image(systemName: healthViewModel.isGoalAchieved ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(healthViewModel.isGoalAchieved ? .green : .secondary)
                    .font(.title2)
                
                Text(healthViewModel.isGoalAchieved ? "Goal Achieved!" : "\(healthViewModel.stepsRemaining) steps to go")
                    .font(.headline)
                    .foregroundColor(healthViewModel.isGoalAchieved ? .green : .primary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(healthViewModel.isGoalAchieved ? Color.green.opacity(0.1) : Color(.systemGray6))
            )
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Progress Visualization Section
    private var progressVisualizationSection: some View {
        VStack(spacing: 16) {
            Text("Progress Breakdown")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                ProgressSegmentView(
                    title: "Morning",
                    steps: morningSteps,
                    color: .orange,
                    totalSteps: healthViewModel.currentSteps
                )
                
                ProgressSegmentView(
                    title: "Afternoon",
                    steps: afternoonSteps,
                    color: .blue,
                    totalSteps: healthViewModel.currentSteps
                )
                
                ProgressSegmentView(
                    title: "Evening",
                    steps: eveningSteps,
                    color: .purple,
                    totalSteps: healthViewModel.currentSteps
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Goal Information Section
    private var goalInformationSection: some View {
        VStack(spacing: 16) {
            Text("Goal Information")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                GoalInfoCard(
                    title: "Daily Goal",
                    value: "\(healthViewModel.dailyGoal)",
                    subtitle: "steps",
                    icon: "target",
                    color: .blue
                )
                
                GoalInfoCard(
                    title: "Weekly Goal",
                    value: "\(healthViewModel.weeklyGoal)",
                    subtitle: "steps",
                    icon: "calendar",
                    color: .green
                )
                
                GoalInfoCard(
                    title: "Average Pace",
                    value: averagePaceText,
                    subtitle: "steps/hour",
                    icon: "speedometer",
                    color: .orange
                )
                
                GoalInfoCard(
                    title: "Estimated Distance",
                    value: estimatedDistanceText,
                    subtitle: "km",
                    icon: "location",
                    color: .purple
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Manual Entry Section
    private var manualEntrySection: some View {
        VStack(spacing: 16) {
            Text("Manual Tracking")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Text("Use manual tracking when your device isn't available or as a backup to your automatic step counting.")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Button(action: {
                showingManualEntry = true
            }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                    
                    Text("Add Manual Steps")
                        .font(.headline)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Milestones Section
    private var milestonesSection: some View {
        VStack(spacing: 16) {
            Text("Today's Milestones")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 8) {
                MilestoneRow(
                    milestone: 2500,
                    achieved: healthViewModel.currentSteps >= 2500,
                    title: "Quarter Goal"
                )
                
                MilestoneRow(
                    milestone: 5000,
                    achieved: healthViewModel.currentSteps >= 5000,
                    title: "Halfway There"
                )
                
                MilestoneRow(
                    milestone: 7500,
                    achieved: healthViewModel.currentSteps >= 7500,
                    title: "Three Quarters"
                )
                
                MilestoneRow(
                    milestone: healthViewModel.dailyGoal,
                    achieved: healthViewModel.currentSteps >= healthViewModel.dailyGoal,
                    title: "Daily Goal"
                )
                
                MilestoneRow(
                    milestone: 22000,
                    achieved: healthViewModel.currentSteps >= 22000,
                    title: "Overachiever"
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    // MARK: - Computed Properties
    private var progressColor: Color {
        switch healthViewModel.progressPercentage {
        case 0..<25: return .red
        case 25..<50: return .orange
        case 50..<75: return .yellow
        case 75..<100: return .blue
        default: return .green
        }
    }
    
    private var morningSteps: Int {
        // Simulate morning steps (in a real app, this would come from time-based data)
        Int(Double(healthViewModel.currentSteps) * 0.3)
    }
    
    private var afternoonSteps: Int {
        Int(Double(healthViewModel.currentSteps) * 0.4)
    }
    
    private var eveningSteps: Int {
        Int(Double(healthViewModel.currentSteps) * 0.3)
    }
    
    private var averagePaceText: String {
        let hoursElapsed = Calendar.current.component(.hour, from: Date())
        guard hoursElapsed > 0 else { return "0" }
        let pace = healthViewModel.currentSteps / hoursElapsed
        return "\(pace)"
    }
    
    private var estimatedDistanceText: String {
        // Rough estimate: 1 step ≈ 0.0008 km
        let distance = Double(healthViewModel.currentSteps) * 0.0008
        return String(format: "%.1f", distance)
    }
}

#Preview {
    StepCounterView()
        .environmentObject(HealthViewModel())
}
