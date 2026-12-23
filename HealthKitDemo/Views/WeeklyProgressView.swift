import SwiftUI
import Charts

struct WeeklyProgressView: View {
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var selectedTimeRange: TimeRange = .week
    @State private var selectedMetric: HealthMetric = .steps
    @State private var showingDetailView = false
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Time range and metric selectors
                    selectionControls
                    
                    // Weekly overview cards
                    weeklyOverviewSection
                    
                    // Main chart
                    chartSection
                    
                    // Statistics summary
                    statisticsSection
                    
                    // Weekly goals progress
                    weeklyGoalsSection
                    
                    // Achievements this week
                    weeklyAchievementsSection
                }
                .padding()
            }
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.large)
//            .toolbar {
//                ToolbarItem(placement: .navigationBarTrailing) {
//                    Button("Details") {
//                        showingDetailView = true
//                    }
//                }
//            }
            .sheet(isPresented: $showingDetailView) {
                DetailedProgressView(timeRange: selectedTimeRange, metric: selectedMetric)
            }
            .onAppear {
                // Load data when view appears
                Task {
                    await healthViewModel.fetchDataForTimeRange(selectedTimeRange)
                }
            }
            .onChange(of: selectedTimeRange) { oldValue, newValue in
                // Fetch data when time range changes
                Task {
                    await healthViewModel.fetchDataForTimeRange(newValue)
                }
            }
        }
    }
    
    // MARK: - Selection Controls
    private var selectionControls: some View {
        VStack(spacing: 16) {
            // Time range picker
            Picker("Time Range", selection: $selectedTimeRange) {
                ForEach(TimeRange.allCases, id: \.self) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            
            // Metric picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(HealthMetric.allCases, id: \.self) { metric in
                        MetricButton(
                            metric: metric,
                            isSelected: selectedMetric == metric
                        ) {
                            selectedMetric = metric
                        }
                    }
                }
                .padding(.horizontal, 0)
            }
        }
    }
    
    // MARK: - Weekly Overview Section
    private var weeklyOverviewSection: some View {
        VStack(spacing: 16) {
            Text(overviewTitle)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: overviewColumns, spacing: 16) {
                OverviewCard(
                    title: "Total Steps",
                    value: "\(totalStepsForRange)",
                    subtitle: subtitleForRange,
                    icon: "figure.walk",
                    color: .blue,
                    trend: weeklyStepsTrend
                )
                
                OverviewCard(
                    title: "Daily Average",
                    value: "\(weeklyAverageSteps)",
                    subtitle: "steps/day",
                    icon: "chart.line.uptrend.xyaxis",
                    color: .green,
                    trend: .neutral
                )
                
                OverviewCard(
                    title: "Goal Progress",
                    value: "\(Int(healthViewModel.weeklyProgressPercentage))%",
                    subtitle: "of weekly goal",
                    icon: "target",
                    color: .orange,
                    trend: goalProgressTrend
                )
                
                OverviewCard(
                    title: "Days Active",
                    value: "\(activeDaysThisWeek)",
                    subtitle: "out of 7 days",
                    icon: "calendar.badge.checkmark",
                    color: .purple,
                    trend: .neutral
                )
            }
        }
    }
    
    // MARK: - Chart Section
    private var chartSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("\(selectedMetric.rawValue) Chart")
                    .font(.headline)
                
                Spacer()
                
                Text(selectedTimeRange.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Chart container
            VStack {
                if healthViewModel.currentStats.isEmpty {
                    // Empty state
                    VStack(spacing: 12) {
                        Image(systemName: "chart.bar")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)
                        
                        Text("No data available")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Start tracking your health data to see progress charts")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(height: 200)
                } else {
                    // Chart view
                    Chart {
                        ForEach(Array(healthViewModel.currentStats.enumerated()), id: \.offset) { index, stat in
                            BarMark(
                                x: .value("Date", dateLabel(for: stat.date)),
                                y: .value(selectedMetric.rawValue, metricValue(for: stat))
                            )
                            .foregroundStyle(selectedMetric.color.gradient)
                            .cornerRadius(4)
                            
                            // Goal line for steps
                            if selectedMetric == .steps {
                                let goal = selectedTimeRange == .threeMonths ? healthViewModel.dailyGoal * 7 : healthViewModel.dailyGoal
                                RuleMark(y: .value("Goal", goal))
                                    .foregroundStyle(.red.opacity(0.5))
                                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 5]))
                            }
                        }
                    }
                    .frame(height: 200)
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .chartXAxis {
                        switch selectedTimeRange {
                        case .week:
                            // Show all 7 days with day names
                            AxisMarks(preset: .aligned) { value in
                                AxisValueLabel()
                                    .font(.caption2)
                            }
                        case .month:
                            // Show limited labels for month - every 5 days
                            AxisMarks { value in
                                if value.index % 5 == 0 {
                                    AxisGridLine()
                                    AxisValueLabel()
                                        .font(.system(size: 10))
                                } else if value.index % 5 == 0 {
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                                        .foregroundStyle(.secondary.opacity(0.3))
                                }
                            }
                        case .threeMonths:
                            // Show very limited labels for 3 months - every 10 days
                            AxisMarks { value in
                                if value.index % 10 == 0 {
                                    AxisGridLine()
                                    AxisValueLabel()
                                        .font(.system(size: 10))
                                } else if value.index % 5 == 0 {
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                                        .foregroundStyle(.secondary.opacity(0.3))
                                }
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
    }
    
    // MARK: - Statistics Section
    private var statisticsSection: some View {
        VStack(spacing: 16) {
            Text("Statistics")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: statisticsColumns, spacing: 12) {
                StatCard(
                    title: "Best Day",
                    value: "\(bestDaySteps)",
                    subtitle: "steps",
                    color: .green
                )
                
                StatCard(
                    title: "Worst Day",
                    value: "\(worstDaySteps)",
                    subtitle: "steps",
                    color: .red
                )
                
                StatCard(
                    title: "Consistency",
                    value: "\(consistencyPercentage)%",
                    subtitle: "goal hit",
                    color: .blue
                )
            }
        }
    }
    
    // MARK: - Weekly Goals Section
    private var weeklyGoalsSection: some View {
        VStack(spacing: 16) {
            Text("Weekly Goals")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                WeeklyGoalRow(
                    title: "Step Goal",
                    current: healthViewModel.weeklySteps,
                    goal: healthViewModel.weeklyGoal,
                    color: .blue,
                    unit: "steps"
                )
                
                WeeklyGoalRow(
                    title: "Active Days",
                    current: activeDaysThisWeek,
                    goal: 7,
                    color: .green,
                    unit: "days"
                )
                
                WeeklyGoalRow(
                    title: "Consistency",
                    current: consistencyPercentage,
                    goal: 100,
                    color: .orange,
                    unit: "%"
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Weekly Achievements Section
    private var weeklyAchievementsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("This Week's Achievements")
                    .font(.headline)
                
                Spacer()
                
                if weeklyAchievements.count > 0 {
                    Text("\(weeklyAchievements.count)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if weeklyAchievements.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "trophy")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    
                    Text("No achievements this week")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Keep up your activity to earn achievements!")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    ForEach(weeklyAchievements.prefix(6), id: \.id) { achievement in
                        WeeklyAchievementCard(achievement: achievement)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Computed Properties
    private var weeklyAverageSteps: Int {
        let stats = healthViewModel.currentStats
        guard !stats.isEmpty else { return 0 }
        let totalSteps = stats.reduce(0) { $0 + $1.steps }
        return totalSteps / stats.count
    }
    
    private var activeDaysThisWeek: Int {
        let stats = healthViewModel.currentStats
        let goal = selectedTimeRange == .threeMonths ? healthViewModel.dailyGoal * 7 : healthViewModel.dailyGoal
        return stats.filter { $0.steps >= goal }.count
    }
    
    private var bestDaySteps: Int {
        healthViewModel.currentStats.map(\.steps).max() ?? 0
    }
    
    private var worstDaySteps: Int {
        healthViewModel.currentStats.map(\.steps).min() ?? 0
    }
    
    private var consistencyPercentage: Int {
        let stats = healthViewModel.currentStats
        guard !stats.isEmpty else { return 0 }
        let goal = selectedTimeRange == .threeMonths ? healthViewModel.dailyGoal * 7 : healthViewModel.dailyGoal
        let goalDays = stats.filter { $0.steps >= goal }.count
        return Int(Double(goalDays) / Double(stats.count) * 100)
    }
    
    private var weeklyStepsTrend: TrendDirection {
        // Compare with previous week (simplified)
        return healthViewModel.weeklySteps > healthViewModel.weeklyGoal / 2 ? .up : .down
    }
    
    private var goalProgressTrend: TrendDirection {
        return healthViewModel.weeklyProgressPercentage >= 50 ? .up : .down
    }
    
    private var weeklyAchievements: [Achievement] {
        let weekStart = Date().startOfWeek()
        // Filter and check if objects are still valid (not deleted)
        return healthViewModel.achievements.filter { achievement in
            guard !achievement.isInvalidated else { return false }
            return achievement.dateEarned >= weekStart
        }
    }
    
    // MARK: - Helper Methods
    private func dayName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter.string(from: date)
    }
    
    private func dateLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        switch selectedTimeRange {
        case .week:
            formatter.dateFormat = "EEE" // Day name (Mon, Tue, Wed)
        case .month:
            // Show day number (1, 5, 10, 15, 20, 25, 30)
            formatter.dateFormat = "d"
        case .threeMonths:
            // For 3 months, show month abbreviation (Sep, Oct, Nov, Dec)
            // Only show month name when it's the start of a new month
            let day = calendar.component(.day, from: date)
            if day <= 7 {
                // Show month name for first week of each month
                formatter.dateFormat = "MMM"
            } else {
                // Show day for other dates
                formatter.dateFormat = "d"
            }
        }
        return formatter.string(from: date)
    }
    
    private func metricValue(for stat: DailyStats) -> Double {
        switch selectedMetric {
        case .steps: return Double(stat.steps)
        case .heartRate: return stat.heartRate
        case .activeEnergy: return stat.activeEnergy
        case .sleep: return stat.sleepHours
        }
    }
    
    private var overviewTitle: String {
        switch selectedTimeRange {
        case .week: return "This Week Overview"
        case .month: return "This Month Overview"
        case .threeMonths: return "3 Months Overview"
        }
    }
    
    private var subtitleForRange: String {
        switch selectedTimeRange {
        case .week: return "This week"
        case .month: return "This month"
        case .threeMonths: return "Last 3 months"
        }
    }
    
    private var totalStepsForRange: Int {
        healthViewModel.currentStats.reduce(0) { $0 + $1.steps }
    }
    
    // MARK: - Adaptive Columns
    private var overviewColumns: [GridItem] {
        if horizontalSizeClass == .regular {
            // iPad: 4 columns
            return Array(repeating: GridItem(.flexible()), count: 4)
        } else {
            // iPhone: 2 columns
            return Array(repeating: GridItem(.flexible()), count: 2)
        }
    }
    
    private var statisticsColumns: [GridItem] {
        if horizontalSizeClass == .regular {
            // iPad: 6 columns
            return Array(repeating: GridItem(.flexible()), count: 6)
        } else {
            // iPhone: 3 columns
            return Array(repeating: GridItem(.flexible()), count: 3)
        }
    }
    
    private var achievementsColumns: [GridItem] {
        if horizontalSizeClass == .regular {
            // iPad: 6 columns
            return Array(repeating: GridItem(.flexible()), count: 6)
        } else {
            // iPhone: 3 columns
            return Array(repeating: GridItem(.flexible()), count: 3)
        }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    WeeklyProgressView()
        .environmentObject(HealthViewModel())
}
