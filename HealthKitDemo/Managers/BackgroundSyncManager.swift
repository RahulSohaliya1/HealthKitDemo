import Foundation
import BackgroundTasks
import HealthKit
import UserNotifications

@MainActor
class BackgroundSyncManager: ObservableObject {
    static let shared = BackgroundSyncManager()
    
    private let backgroundTaskIdentifier = "com.prodev.app.HealthKitDemo.backgroundSync"
    private let healthKitManager = HealthKitManager.shared
    private let realmManager = RealmManager.shared
    
    @Published var lastBackgroundSync: Date?
    @Published var backgroundSyncEnabled: Bool = true
    
    private var syncTimer: Timer?
    
    private init() {
        setupNotifications()
    }
    
    // MARK: - Background Task Registration
    
    func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: backgroundTaskIdentifier, using: nil) { task in
            self.handleBackgroundSync(task: task as! BGAppRefreshTask)
        }
    }
    
    // MARK: - Background Sync Management
    
    func startBackgroundSync() {
        guard backgroundSyncEnabled else { return }
        
        // Schedule immediate sync
        scheduleBackgroundSync()
        
        // Start periodic sync timer (every 15 minutes when app is active)
        startPeriodicSync()
        
        // Setup HealthKit observer for real-time updates
        setupHealthKitObserver()
    }
    
    func stopBackgroundSync() {
        syncTimer?.invalidate()
        syncTimer = nil
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: backgroundTaskIdentifier)
    }
    
    private func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 minutes
        
        do {
            try BGTaskScheduler.shared.submit(request)
            print("Background sync scheduled successfully")
        } catch {
            print("Failed to schedule background sync: \(error)")
        }
    }
    
     func handleBackgroundSync(task: BGAppRefreshTask) {
        // Schedule the next background sync
        scheduleBackgroundSync()
        
        // Set expiration handler
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }
        
        // Perform sync
        Task {
//            do {
                await performBackgroundSync()
                task.setTaskCompleted(success: true)
//            } catch {
//                print("Background sync failed: \(error)")
//                task.setTaskCompleted(success: false)
//            }
        }
    }
    
    // MARK: - Periodic Sync (Foreground)
    
    private func startPeriodicSync() {
        syncTimer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { _ in
            Task {
                await self.performForegroundSync()
            }
        }
    }
    
    // MARK: - Sync Operations
    
    @MainActor
    private func performBackgroundSync() async {
        guard healthKitManager.isAuthorized else { return }
        
        do {
            // Fetch latest health data
            let todayMetrics = try await healthKitManager.fetchTodaysHealthData()
            let weeklyMetrics = try await healthKitManager.fetchWeeklyHealthData()
            
            // Save to Realm
            await saveHealthMetrics(todayMetrics)
            await saveWeeklyMetrics(weeklyMetrics)
            
            // Update sync timestamp
            lastBackgroundSync = Date()
            
            // Check for achievements and send notifications
            await checkAchievementsAndNotify()
            
            // Clean up old data
            await realmManager.cleanupOldData(olderThanDays: 90)
            
            print("Background sync completed successfully")
            
        } catch {
            print("Background sync error: \(error)")
        }
    }
    
    @MainActor
    private func performForegroundSync() async {
        guard healthKitManager.isAuthorized else { return }
        
        do {
            let todayMetrics = try await healthKitManager.fetchTodaysHealthData()
            await saveHealthMetrics(todayMetrics)
            
            lastBackgroundSync = Date()
            
            // Post notification for UI updates
            NotificationCenter.default.post(name: .healthDataUpdated, object: nil)
            
        } catch {
            print("Foreground sync error: \(error)")
        }
    }
    
    // MARK: - Data Saving
    
    private func saveHealthMetrics(_ metrics: HealthMetrics) async {
        let healthData = HealthDataEntry(
            steps: metrics.steps,
            heartRate: metrics.heartRate,
            activeEnergy: metrics.activeEnergy,
            sleepHours: metrics.sleepHours,
            deviceName: metrics.deviceName,
            syncedFromHealthKit: true
        )
        
        await realmManager.save(healthData)
    }
    
    private func saveWeeklyMetrics(_ weeklyMetrics: [HealthMetrics]) async {
        let healthDataEntries = weeklyMetrics.map { metrics in
            HealthDataEntry(
                steps: metrics.steps,
                heartRate: metrics.heartRate,
                activeEnergy: metrics.activeEnergy,
                sleepHours: metrics.sleepHours,
                deviceName: metrics.deviceName,
                syncedFromHealthKit: true
            )
        }
        
        await realmManager.save(healthDataEntries)
        
        // Update weekly progress
        let totalSteps = weeklyMetrics.reduce(0) { $0 + $1.steps }
        let weekStart = Date().startOfWeek()
        
        let weeklyProgress = WeeklyProgress(
            weekStartDate: weekStart,
            totalSteps: totalSteps,
            weeklyGoal: 70000
        )
        
        await realmManager.save(weeklyProgress)
    }
    
    // MARK: - Achievement Checking and Notifications
    
    private func checkAchievementsAndNotify() async {
        let todayData = await realmManager.getTodaysHealthData()
        let weeklyData = await realmManager.getWeeklyHealthData()
        
        guard let todayData = todayData else { return }
        
        var notifications: [String] = []
        
        // Check daily step goal
        if todayData.steps >= 10000 {
            let existingAchievement = await realmManager.fetchFirst(
                Achievement.self,
                predicate: NSPredicate(format: "title == %@ AND dateEarned >= %@", "Daily Goal Achieved", Calendar.current.startOfDay(for: Date()) as NSDate)
            )
            
            if existingAchievement == nil {
                let achievement = Achievement(
                    title: "Daily Goal Achieved",
                    description: "You've reached your daily step goal of 10,000 steps!",
                    iconName: "checkmark.circle.fill",
                    category: "Daily"
                )
                await realmManager.save(achievement)
                notifications.append("🎉 Daily goal achieved! You've walked 10,000 steps today!")
            }
        }
        
        // Check weekly goal
        let weeklySteps = weeklyData.reduce(0) { $0 + $1.steps }
        if weeklySteps >= 70000 {
            let weekStart = Date().startOfWeek()
            let existingWeeklyAchievement = await realmManager.fetchFirst(
                Achievement.self,
                predicate: NSPredicate(format: "title == %@ AND dateEarned >= %@", "Weekly Goal Achieved", weekStart as NSDate)
            )
            
            if existingWeeklyAchievement == nil {
                let achievement = Achievement(
                    title: "Weekly Goal Achieved",
                    description: "Amazing! You've completed your weekly goal of 70,000 steps!",
                    iconName: "star.fill",
                    category: "Weekly"
                )
                await realmManager.save(achievement)
                notifications.append("⭐ Weekly goal smashed! 70,000 steps completed!")
            }
        }
        
        // Check for step milestones
        if todayData.steps >= 15000 {
            let existingMilestone = await realmManager.fetchFirst(
                Achievement.self,
                predicate: NSPredicate(format: "title == %@ AND dateEarned >= %@", "Step Master", Calendar.current.startOfDay(for: Date()) as NSDate)
            )
            
            if existingMilestone == nil {
                let achievement = Achievement(
                    title: "Step Master",
                    description: "Incredible! You've walked over 15,000 steps today!",
                    iconName: "crown.fill",
                    category: "Milestone"
                )
                await realmManager.save(achievement)
                notifications.append("👑 Step Master! Over 15,000 steps today!")
            }
        }
        
        // Send notifications
        for notification in notifications {
            await sendLocalNotification(title: "Health Achievement", body: notification)
        }
    }
    
    // MARK: - HealthKit Observer
    
    private func setupHealthKitObserver() {
        NotificationCenter.default.addObserver(
            forName: .healthDataUpdated,
            object: nil,
            queue: .main
        ) { _ in
            Task {
                await self.performForegroundSync()
            }
        }
    }
    
    // MARK: - Notifications Setup
    
    private func setupNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("Notification authorization error: \(error)")
            }
        }
    }
    
    private func sendLocalNotification(title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.badge = 1
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("Failed to send notification: \(error)")
        }
    }
    
    // MARK: - Settings
    
    func toggleBackgroundSync() {
        backgroundSyncEnabled.toggle()
        
        if backgroundSyncEnabled {
            startBackgroundSync()
        } else {
            stopBackgroundSync()
        }
    }
    
    func forceSyncNow() async {
        await performForegroundSync()
    }
    
    // MARK: - Sync Status
    
    var syncStatus: String {
        guard let lastSync = lastBackgroundSync else {
            return "Never synced"
        }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return "Last synced \(formatter.localizedString(for: lastSync, relativeTo: Date()))"
    }
    
    var isRecentlysynced: Bool {
        guard let lastSync = lastBackgroundSync else { return false }
        return Date().timeIntervalSince(lastSync) < 30 * 60 // Within 30 minutes
    }
}

// MARK: - Background Task Extensions

extension BackgroundSyncManager {
    func handleAppDidEnterBackground() {
        scheduleBackgroundSync()
    }
    
    func handleAppWillEnterForeground() {
        Task {
            await performForegroundSync()
        }
    }
}
