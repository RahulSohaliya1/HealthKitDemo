import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var showingGoalSheet = false
    @State private var showingManualEntry = false
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header with sync status
                    headerSection
                    
                    // Main stats cards
                    statsCardsSection
                    
                    // Progress rings
                    progressRingsSection
                    
                    // Quick actions
                    quickActionsSection
                    
                    // Recent achievements
                    achievementsSection
                    
                    // Device connections
                    deviceConnectionsSection
                }
                .padding()
            }
            .navigationTitle("Health Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sync") {
                        Task {
                            await healthViewModel.syncHealthData()
                        }
                    }
                    .disabled(healthViewModel.isLoading)
                }
            }
            .refreshable {
                await healthViewModel.syncHealthData()
            }
            .onAppear {
                // Update device connections when view appears
                Task {
                    await healthViewModel.updateDeviceConnections()
                }
            }
            .sheet(isPresented: $showingGoalSheet) {
                GoalSettingsView()
            }
            .sheet(isPresented: $showingManualEntry) {
                ManualStepEntryView()
            }
        }
    }
    
// MARK: - Supporting Views
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Good \(greetingTime)")
                        .font(.title2)
                        .fontWeight(.medium)
                    
                    if let lastSync = healthViewModel.lastSyncDate {
                        Text("Last synced \(lastSync, style: .relative) ago")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if healthViewModel.isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }
            
            if !healthViewModel.isHealthKitAuthorized {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("HealthKit access required")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Stats Cards Section
    private var statsCardsSection: some View {
        LazyVGrid(columns: adaptiveColumns, spacing: 16) {
            StatsCard(
                title: "Steps Today",
                value: "\(healthViewModel.currentSteps)",
                subtitle: "\(healthViewModel.stepsRemaining) remaining",
                icon: "figure.walk",
                color: .blue,
                progress: healthViewModel.dailyProgress
            )
            
            StatsCard(
                title: "Heart Rate",
                value: healthViewModel.currentHeartRate > 0 ? "\(Int(healthViewModel.currentHeartRate))" : "--",
                subtitle: "BPM",
                icon: "heart.fill",
                color: .red,
                progress: nil
            )
            
            StatsCard(
                title: "Active Energy",
                value: "\(Int(healthViewModel.activeEnergy))",
                subtitle: "kcal",
                icon: "flame.fill",
                color: .orange,
                progress: nil
            )
            
            StatsCard(
                title: "Sleep",
                value: healthViewModel.sleepHours > 0 ? String(format: "%.1f", healthViewModel.sleepHours) : "--",
                subtitle: "hours",
                icon: "moon.fill",
                color: .purple,
                progress: nil
            )
        }
    }
    
    // MARK: - Progress Rings Section
    private var progressRingsSection: some View {
        VStack(spacing: 16) {
            Text("Today's Progress")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 30) {
                ProgressRingView(
                    progress: healthViewModel.dailyProgress,
                    title: "Daily Goal",
                    subtitle: "\(Int(healthViewModel.progressPercentage))%",
                    color: .blue,
                    size: 120
                )
                
                VStack(alignment: .leading, spacing: 12) {
                    ProgressBarView(
                        title: "Steps",
                        current: healthViewModel.currentSteps,
                        goal: healthViewModel.dailyGoal,
                        color: .blue
                    )
                    
                    ProgressBarView(
                        title: "Weekly",
                        current: healthViewModel.weeklySteps,
                        goal: healthViewModel.weeklyGoal,
                        color: .green
                    )
                    
                    if healthViewModel.activeEnergy > 0 {
                        ProgressBarView(
                            title: "Energy",
                            current: Int(healthViewModel.activeEnergy),
                            goal: 400,
                            color: .orange
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Quick Actions Section
    private var quickActionsSection: some View {
        VStack(spacing: 16) {
            Text("Quick Actions")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: quickActionColumns, spacing: 12) {
                QuickActionButton(
                    title: "Add Steps",
                    icon: "plus.circle.fill",
                    color: .blue
                ) {
                    showingManualEntry = true
                }
                
                QuickActionButton(
                    title: "Set Goal",
                    icon: "target",
                    color: .green
                ) {
                    showingGoalSheet = true
                }
                
                QuickActionButton(
                    title: "Sync Now",
                    icon: "arrow.clockwise",
                    color: .orange
                ) {
                    Task {
                        await healthViewModel.syncHealthData()
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Achievements Section
    private var achievementsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Recent Achievements")
                    .font(.headline)
                
                Spacer()
                
                if !healthViewModel.achievements.isEmpty {
                    Text("\(healthViewModel.achievements.count)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if healthViewModel.achievements.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "trophy")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No achievements yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Keep walking to earn your first achievement!")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(healthViewModel.achievements.prefix(5)), id: \.id) { achievement in
                            AchievementCard(achievement: achievement)
                        }
                    }
                    .padding(.horizontal, 0)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Device Connections Section
    private var deviceConnectionsSection: some View {
        VStack(spacing: 16) {
            Text("Connected Devices")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if healthViewModel.deviceConnections.isEmpty {
                HStack {
                    Image(systemName: "iphone")
                        .foregroundColor(.secondary)
                    Text("No devices connected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(healthViewModel.deviceConnections, id: \.self) { device in
                        HStack {
                            Image(systemName: deviceIcon(for: device))
                                .foregroundColor(.green)
                            Text(device)
                                .font(.caption)
                            Spacer()
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Adaptive Layout
    private var adaptiveColumns: [GridItem] {
        if horizontalSizeClass == .regular {
            // iPad: 4 columns
            return [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ]
        } else {
            // iPhone: 2 columns
            return [
                GridItem(.flexible()),
                GridItem(.flexible())
            ]
        }
    }
    
    private var quickActionColumns: [GridItem] {
        if horizontalSizeClass == .regular {
            // iPad: 6 columns for more actions per row
            return Array(repeating: GridItem(.flexible()), count: 6)
        } else {
            // iPhone: 3 columns
            return Array(repeating: GridItem(.flexible()), count: 3)
        }
    }
}

#Preview {
    DashboardView()
        .environmentObject(HealthViewModel())
}
