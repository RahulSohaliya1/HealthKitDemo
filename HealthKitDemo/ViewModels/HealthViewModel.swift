import Foundation
import SwiftUI
import HealthKit
import RealmSwift
import Combine

@MainActor
class HealthViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentSteps: Int = 0
    @Published var dailyGoal: Int = 10000
    @Published var weeklyGoal: Int = 70000
    @Published var currentHeartRate: Double = 0.0
    @Published var activeEnergy: Double = 0.0
    @Published var sleepHours: Double = 0.0
    @Published var weeklySteps: Int = 0
    @Published var dailyProgress: Double = 0.0
    @Published var weeklyProgress: Double = 0.0
    @Published var isHealthKitAuthorized: Bool = false
    @Published var lastSyncDate: Date?
    @Published var deviceConnections: [String] = []
    @Published var achievements: [Achievement] = []
    @Published var weeklyStats: [DailyStats] = []
    @Published var monthlyStats: [DailyStats] = []
    @Published var threeMonthStats: [DailyStats] = []
    @Published var currentTimeRange: TimeRange = .week
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // MARK: - Private Properties
    private let healthKitManager = HealthKitManager.shared
    private let realmManager = RealmManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var healthKitObserverQuery: HKObserverQuery?
    
    // MARK: - Initialization
    init() {
        setupBindings()
        loadStoredData()
        startRealTimeUpdates()
    }
    
    // MARK: - Setup Methods
    private func setupBindings() {
        // Bind HealthKit authorization status
        healthKitManager.$isAuthorized
            .receive(on: DispatchQueue.main)
            .assign(to: \.isHealthKitAuthorized, on: self)
            .store(in: &cancellables)
        
        // Update progress when steps change
        $currentSteps
            .combineLatest($dailyGoal)
            .map { steps, goal in
                guard goal > 0 else { return 0.0 }
                return min(Double(steps) / Double(goal), 1.0)
            }
            .assign(to: \.dailyProgress, on: self)
            .store(in: &cancellables)
        
        // Update weekly progress
        $weeklySteps
            .combineLatest($weeklyGoal)
            .map { steps, goal in
                guard goal > 0 else { return 0.0 }
                return min(Double(steps) / Double(goal), 1.0)
            }
            .assign(to: \.weeklyProgress, on: self)
            .store(in: &cancellables)
    }
    
    private func loadStoredData() {
        Task {
            await loadSavedGoals()
            await loadTodaysData()
            await loadWeeklyData()
            await loadAchievements()
            await updateDeviceConnections()
        }
    }
    
    private func startRealTimeUpdates() {
        // Start real-time step counting
        Timer.publish(every: 30, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task {
                    await self?.syncHealthData()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    func requestHealthKitPermissions() {
        Task {
            isLoading = true
            do {
                try await healthKitManager.requestAuthorization()
                await syncHealthData()
            } catch {
                errorMessage = "Failed to authorize HealthKit: \(error.localizedDescription)"
            }
            isLoading = false
        }
    }
    
    func syncHealthData() async {
        guard isHealthKitAuthorized else { return }
        
        do {
            // Sync today's data
            let todayMetrics = try await healthKitManager.fetchTodaysHealthData()
            await updateTodaysData(with: todayMetrics)
        } catch {
            print("⚠️ Failed to sync today's data: \(error.localizedDescription)")
            // Continue with other syncs even if today's data fails
        }
        
        do {
            // Sync weekly data
            let weeklyMetrics = try await healthKitManager.fetchWeeklyHealthData()
            await updateWeeklyData(with: weeklyMetrics)
        } catch {
            print("⚠️ Failed to sync weekly data: \(error.localizedDescription)")
            // Set empty stats if sync fails
            await MainActor.run {
                weeklyStats = []
            }
        }
        
        do {
            // Sync monthly data
            let monthlyMetrics = try await healthKitManager.fetchMonthlyHealthData()
            await updateMonthlyData(with: monthlyMetrics)
        } catch {
            print("⚠️ Failed to sync monthly data: \(error.localizedDescription)")
            await MainActor.run {
                monthlyStats = []
            }
        }
        
        do {
            // Sync 3-month data
            let threeMonthMetrics = try await healthKitManager.fetchThreeMonthHealthData()
            await updateThreeMonthData(with: threeMonthMetrics)
        } catch {
            print("⚠️ Failed to sync 3-month data: \(error.localizedDescription)")
            await MainActor.run {
                threeMonthStats = []
            }
        }
        
        // Update device connections (non-critical)
        await updateDeviceConnections()
        
        // Check for new achievements
        await checkForAchievements()
        
        lastSyncDate = Date()
    }
    
    func fetchDataForTimeRange(_ timeRange: TimeRange) async {
        guard isHealthKitAuthorized else {
            // If not authorized, set empty stats
            await MainActor.run {
                switch timeRange {
                case .week:
                    weeklyStats = []
                case .month:
                    monthlyStats = []
                case .threeMonths:
                    threeMonthStats = []
                }
            }
            return
        }
        
        isLoading = true
        currentTimeRange = timeRange
        
        do {
            let metrics: [HealthMetrics]
            
            switch timeRange {
            case .week:
                metrics = try await healthKitManager.fetchWeeklyHealthData()
                await updateWeeklyData(with: metrics)
            case .month:
                metrics = try await healthKitManager.fetchMonthlyHealthData()
                await updateMonthlyData(with: metrics)
            case .threeMonths:
                metrics = try await healthKitManager.fetchThreeMonthHealthData()
                await updateThreeMonthData(with: metrics)
            }
            
            // Clear any previous error messages on success
            await MainActor.run {
                errorMessage = nil
            }
        } catch {
            // Log error but don't show to user if it's just "no data available"
            let errorDescription = error.localizedDescription
            if !errorDescription.contains("No data available") {
                await MainActor.run {
                    errorMessage = "Failed to fetch \(timeRange.rawValue) data: \(errorDescription)"
                }
            }
            print("⚠️ Failed to fetch \(timeRange.rawValue) data: \(errorDescription)")
            
            // Set empty stats on error so UI doesn't break
            await MainActor.run {
                switch timeRange {
                case .week:
                    weeklyStats = []
                case .month:
                    monthlyStats = []
                case .threeMonths:
                    threeMonthStats = []
                }
            }
        }
        
        isLoading = false
    }
    
    func addManualSteps(_ steps: Int) async {
        await MainActor.run {
            errorMessage = nil
            isLoading = true
        }
        
        guard isHealthKitAuthorized else {
            await MainActor.run {
                errorMessage = "HealthKit write permission is required. Please enable it in Settings."
                isLoading = false
            }
            // If not authorized, just save to Realm
            let healthData = HealthDataEntry(
                steps: steps,
                deviceName: "Manual Entry",
                syncedFromHealthKit: false
            )
            await realmManager.save(healthData)
            await loadTodaysData()
            await checkForAchievements()
            await loadWeeklyData()
            return
        }
        
        // Step 1: Get current total from HealthKit before adding
        var currentTotal = 0
        do {
            let beforeMetrics = try await healthKitManager.fetchTodaysHealthData()
            currentTotal = beforeMetrics.steps
            print("📊 Current steps in HealthKit before adding: \(currentTotal)")
        } catch {
            print("⚠️ Could not fetch current steps: \(error.localizedDescription)")
        }
        
        // Step 2: Save to HealthKit
        do {
            try await healthKitManager.saveSteps(steps)
            print("✅ Successfully saved \(steps) steps to HealthKit")
        } catch {
            print("❌ Failed to save steps to HealthKit: \(error.localizedDescription)")
            await MainActor.run {
                errorMessage = "Failed to sync to Health app: \(error.localizedDescription)"
                isLoading = false
            }
            // Still save to Realm as backup
            let healthData = HealthDataEntry(
                steps: steps,
                deviceName: "Manual Entry",
                syncedFromHealthKit: false
            )
            await realmManager.save(healthData)
            await loadTodaysData()
            return
        }
        
        // Step 3: Wait for HealthKit to process (increased wait time)
        try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
        
        // Step 4: Sync from HealthKit to get the updated total (includes all sources)
        var retryCount = 0
        var synced = false
        
        while retryCount < 3 && !synced {
            do {
                let todayMetrics = try await healthKitManager.fetchTodaysHealthData()
                let newTotal = todayMetrics.steps
                
                print("📊 Steps in HealthKit after adding: \(newTotal) (was \(currentTotal), added \(steps))")
                
                // Verify the steps were added (new total should be >= old total + added steps)
                if newTotal >= currentTotal {
                    await updateTodaysData(with: todayMetrics)
                    
                    // Also update weekly data
                    await loadWeeklyData()
                    
                    // Check for achievements
                    await checkForAchievements()
                    
                    print("✅ Successfully synced data from HealthKit. Total steps: \(newTotal)")
                    synced = true
                } else {
                    print("⚠️ Steps not yet reflected in HealthKit. Retrying... (attempt \(retryCount + 1))")
                    retryCount += 1
                    if retryCount < 3 {
                        try? await Task.sleep(nanoseconds: 1_000_000_000) // Wait 1 more second
                    }
                }
            } catch {
                print("⚠️ Failed to sync from HealthKit: \(error.localizedDescription). Retrying... (attempt \(retryCount + 1))")
                retryCount += 1
                if retryCount < 3 {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                } else {
                    // Final fallback: update with expected total
                    await MainActor.run {
                        currentSteps = currentTotal + steps
                    }
                    await loadWeeklyData()
                }
            }
        }
        
        await MainActor.run {
            isLoading = false
        }
    }
    
    func updateDailyGoal(_ newGoal: Int) {
        dailyGoal = newGoal
        
        Task {
            let goal = DailyGoal(stepGoal: newGoal)
            await realmManager.save(goal)
        }
    }
    
    func updateWeeklyGoal(_ newGoal: Int) async {
        await MainActor.run {
            weeklyGoal = newGoal
        }
        
        print("🔄 Updating weekly goal to: \(newGoal)")
        
        // Delete old weekly progress entries
        let allProgress = await realmManager.fetch(WeeklyProgress.self)
        print("📊 Found \(allProgress.count) existing weekly progress entries")
        await realmManager.delete(allProgress)
        
        // Save new weekly goal
        let weekStart = Date().startOfWeek()
        let progress = WeeklyProgress(
            weekStartDate: weekStart,
            totalSteps: weeklySteps,
            weeklyGoal: newGoal
        )
        await realmManager.save(progress)
        
        // Verify it was saved
        let verification = await realmManager.getCurrentWeeklyProgress()
        if let verified = verification {
            print("✅ Weekly goal saved and verified: \(verified.weeklyGoal)")
        } else {
            print("❌ Failed to verify weekly goal save")
        }
    }
    
    func resetAllData() async {
        // Clear all published properties first to avoid accessing deleted Realm objects
        await MainActor.run {
            currentSteps = 0
            currentHeartRate = 0.0
            activeEnergy = 0.0
            sleepHours = 0.0
            weeklySteps = 0
            dailyProgress = 0.0
            weeklyProgress = 0.0
            achievements = [] // Clear achievements array before deletion
            weeklyStats = []
            monthlyStats = []
            threeMonthStats = []
            deviceConnections = []
            lastSyncDate = nil
            errorMessage = nil
            // Reset goals to default
            dailyGoal = 10000
            weeklyGoal = 70000
        }
        
        // Delete all data from Realm
        await realmManager.deleteAll()
        
        // Reload data (will be empty now)
        await loadTodaysData()
        await loadWeeklyData()
        await loadAchievements()
        await updateDeviceConnections()
        
        print("✅ All data has been reset")
    }
    
    private func loadSavedGoals() async {
        print("🔄 Loading saved goals from Realm...")
        
        // Load daily goal
        if let savedDailyGoal = await realmManager.getCurrentDailyGoal() {
            await MainActor.run {
                dailyGoal = savedDailyGoal.stepGoal
            }
            print("✅ Loaded saved daily goal: \(savedDailyGoal.stepGoal)")
        } else {
            // Save default goal if none exists
            let defaultGoal = DailyGoal(stepGoal: 10000)
            await realmManager.save(defaultGoal)
            await MainActor.run {
                dailyGoal = 10000
            }
            print("📊 Created default daily goal: 10000")
        }
        
        // Load weekly goal
        if let savedWeeklyProgress = await realmManager.getCurrentWeeklyProgress() {
            let savedGoal = savedWeeklyProgress.weeklyGoal
            await MainActor.run {
                weeklyGoal = savedGoal
            }
            print("✅ Loaded saved weekly goal: \(savedGoal)")
        } else {
            // Save default weekly goal if none exists
            let defaultProgress = WeeklyProgress(
                weekStartDate: Date().startOfWeek(),
                totalSteps: 0,
                weeklyGoal: 70000
            )
            await realmManager.save(defaultProgress)
            await MainActor.run {
                weeklyGoal = 70000
            }
            print("📊 Created default weekly goal: 70000")
        }
        
        print("📊 Final goals - Daily: \(dailyGoal), Weekly: \(weeklyGoal)")
    }
    
    // MARK: - Private Methods
    private func updateTodaysData(with metrics: HealthMetrics) async {
        // Update UI immediately on main thread
        await MainActor.run {
            currentSteps = metrics.steps
            currentHeartRate = metrics.heartRate
            activeEnergy = metrics.activeEnergy
            sleepHours = metrics.sleepHours
            
            // Update progress
            dailyProgress = dailyGoal > 0 ? min(Double(metrics.steps) / Double(dailyGoal), 1.0) : 0.0
        }
        
        // Delete existing entries for today to avoid duplicates
        let today = Date().startOfDay()
        let todayData = await realmManager.fetch(HealthDataEntry.self)
            .filter("date >= %@ AND date < %@", today, today.addingTimeInterval(86400))
        
        // Delete old entries for today
        await realmManager.delete(todayData)
        
        // Save the new synced data from HealthKit (this is the total for today)
        let healthData = HealthDataEntry(
            steps: metrics.steps,
            heartRate: metrics.heartRate,
            activeEnergy: metrics.activeEnergy,
            sleepHours: metrics.sleepHours,
            deviceName: metrics.deviceName,
            syncedFromHealthKit: true
        )
        
        await realmManager.save(healthData)
        
        print("📱 Updated UI: Steps = \(metrics.steps), Heart Rate = \(metrics.heartRate), Energy = \(metrics.activeEnergy)")
    }
    
    private func updateWeeklyData(with weeklyMetrics: [HealthMetrics]) async {
        weeklySteps = weeklyMetrics.reduce(0) { $0 + $1.steps }
        
        // Create weekly stats for chart
        weeklyStats = weeklyMetrics.map { metrics in
            let progressPercentage = Double(metrics.steps) / Double(dailyGoal)
            let goalAchieved = metrics.steps >= dailyGoal
            
            return DailyStats(
                date: metrics.date,
                steps: metrics.steps,
                heartRate: metrics.heartRate,
                activeEnergy: metrics.activeEnergy,
                sleepHours: metrics.sleepHours,
                goalAchieved: goalAchieved,
                progressPercentage: progressPercentage
            )
        }
        
        // Save weekly progress
        let weekStart = Date().startOfWeek()
        let weeklyProgress = WeeklyProgress(
            weekStartDate: weekStart,
            totalSteps: weeklySteps,
            weeklyGoal: weeklyGoal
        )
        
        await realmManager.save(weeklyProgress)
    }
    
    private func updateMonthlyData(with monthlyMetrics: [HealthMetrics]) async {
        // Create monthly stats for chart
        monthlyStats = monthlyMetrics.map { metrics in
            let progressPercentage = Double(metrics.steps) / Double(dailyGoal)
            let goalAchieved = metrics.steps >= dailyGoal
            
            return DailyStats(
                date: metrics.date,
                steps: metrics.steps,
                heartRate: metrics.heartRate,
                activeEnergy: metrics.activeEnergy,
                sleepHours: metrics.sleepHours,
                goalAchieved: goalAchieved,
                progressPercentage: progressPercentage
            )
        }
    }
    
    private func updateThreeMonthData(with threeMonthMetrics: [HealthMetrics]) async {
        // Create 3-month stats for chart (aggregated by week)
        threeMonthStats = threeMonthMetrics.map { metrics in
            let progressPercentage = Double(metrics.steps) / Double(dailyGoal * 7) // Weekly goal
            let goalAchieved = metrics.steps >= (dailyGoal * 7)
            
            return DailyStats(
                date: metrics.date,
                steps: metrics.steps,
                heartRate: metrics.heartRate,
                activeEnergy: metrics.activeEnergy,
                sleepHours: metrics.sleepHours,
                goalAchieved: goalAchieved,
                progressPercentage: progressPercentage
            )
        }
    }
    
    // Get stats for current time range
    var currentStats: [DailyStats] {
        switch currentTimeRange {
        case .week:
            return weeklyStats
        case .month:
            return monthlyStats
        case .threeMonths:
            return threeMonthStats
        }
    }
    
    private func loadTodaysData() async {
        // Always sync from HealthKit first if authorized to get the most up-to-date data
        if isHealthKitAuthorized {
            do {
                let todayMetrics = try await healthKitManager.fetchTodaysHealthData()
                await updateTodaysData(with: todayMetrics)
                return
            } catch {
                print("⚠️ Failed to fetch today's data from HealthKit, falling back to Realm: \(error.localizedDescription)")
                // Fall through to Realm fallback
            }
        }
        
        // Fallback: Load from Realm if HealthKit sync fails or not authorized
        let today = Date().startOfDay()
        let todayData = await realmManager.fetch(HealthDataEntry.self)
            .filter("date >= %@ AND date < %@", today, today.addingTimeInterval(86400))

        let totalSteps = todayData.reduce(0) { $0 + $1.steps }
        let avgHeartRate = todayData.isEmpty ? 0.0 : todayData.map(\.heartRate).reduce(0, +) / Double(todayData.count)
        let totalActiveEnergy = todayData.map(\.activeEnergy).reduce(0, +)
        let totalSleep = todayData.map(\.sleepHours).reduce(0, +)

        await MainActor.run {
            currentSteps = totalSteps
            currentHeartRate = avgHeartRate
            activeEnergy = totalActiveEnergy
            sleepHours = totalSleep
        }
    }
    
    private func loadWeeklyData() async {
        let weekStart = Date().startOfWeek()
        let weekEnd = Date().endOfWeek()
        
        let weeklyData = await realmManager.fetch(HealthDataEntry.self)
            .filter("date >= %@ AND date <= %@", weekStart, weekEnd)
        
        weeklySteps = weeklyData.reduce(0) { $0 + $1.steps }
    }
    
    private func loadAchievements() async {
        let allAchievements = await realmManager.fetch(Achievement.self)
        // Convert to array and check if objects are still valid
        let validAchievements = allAchievements.compactMap { achievement -> Achievement? in
            // Check if the object is still valid (not deleted)
            guard !achievement.isInvalidated else { return nil }
            return achievement
        }
        await MainActor.run {
            // Sort by dateEarned in descending order (most recent first)
            achievements = validAchievements.sorted { $0.dateEarned > $1.dateEarned }
        }
    }
    
    func updateDeviceConnections() async {
        // Get connected devices from HealthKit
        guard isHealthKitAuthorized else {
            deviceConnections = []
            return
        }
        
        let devices = await healthKitManager.getConnectedDevices()
        await MainActor.run {
            deviceConnections = devices
        }
    }
    
    private func checkForAchievements() async {
        var newAchievements: [Achievement] = []
        
        // Check for step milestones
        if currentSteps >= 10000 && !hasAchievement("First 10K") {
            newAchievements.append(Achievement(
                title: "First 10K",
                description: "Reached 10,000 steps in a day!",
                iconName: "figure.walk.circle.fill",
                category: "Steps"
            ))
        }
        
        if currentSteps >= 15000 && !hasAchievement("Step Master") {
            newAchievements.append(Achievement(
                title: "Step Master",
                description: "Walked 15,000 steps in a single day!",
                iconName: "crown.fill",
                category: "Steps"
            ))
        }
        
        // Check for weekly goals
        if weeklySteps >= weeklyGoal && !hasAchievement("Weekly Warrior") {
            newAchievements.append(Achievement(
                title: "Weekly Warrior",
                description: "Completed your weekly step goal!",
                iconName: "star.fill",
                category: "Weekly"
            ))
        }
        
        // Check for consistency
        let consecutiveDays = await getConsecutiveDaysWithGoal()
        if consecutiveDays >= 7 && !hasAchievement("Week Streak") {
            newAchievements.append(Achievement(
                title: "Week Streak",
                description: "Reached daily goal for 7 consecutive days!",
                iconName: "flame.fill",
                category: "Consistency"
            ))
        }
        
        // Save new achievements
        for achievement in newAchievements {
            await realmManager.save(achievement)
        }
        
        if !newAchievements.isEmpty {
            await loadAchievements()
        }
    }
    
    private func hasAchievement(_ title: String) -> Bool {
        return achievements.contains { $0.title == title }
    }
    
    private func getConsecutiveDaysWithGoal() async -> Int {
        let calendar = Calendar.current
        var consecutiveDays = 0
        var currentDate = Date().startOfDay()
        
        for _ in 0..<30 { // Check last 30 days
            let dayData = await realmManager.fetch(HealthDataEntry.self)
                .filter("date >= %@ AND date < %@", currentDate, currentDate.addingTimeInterval(86400))
                .first
            
            if let data = dayData, data.steps >= dailyGoal {
                consecutiveDays += 1
            } else {
                break
            }
            
            currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate) ?? currentDate
        }
        
        return consecutiveDays
    }
}

// MARK: - Extensions
extension HealthViewModel {
    var progressPercentage: Double {
        guard dailyGoal > 0 else { return 0.0 }
        return min(Double(currentSteps) / Double(dailyGoal) * 100, 100.0)
    }
    
    var weeklyProgressPercentage: Double {
        guard weeklyGoal > 0 else { return 0.0 }
        return min(Double(weeklySteps) / Double(weeklyGoal) * 100, 100.0)
    }
    
    var stepsRemaining: Int {
        return max(0, dailyGoal - currentSteps)
    }
    
    var weeklyStepsRemaining: Int {
        return max(0, weeklyGoal - weeklySteps)
    }
    
    var isGoalAchieved: Bool {
        return currentSteps >= dailyGoal
    }
    
    var isWeeklyGoalAchieved: Bool {
        return weeklySteps >= weeklyGoal
    }
}
