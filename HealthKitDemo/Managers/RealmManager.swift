import Foundation
import RealmSwift

@MainActor
class RealmManager: ObservableObject {
    static let shared = RealmManager()
    
    private var realm: Realm {
        do {
            return try Realm()
        } catch {
            fatalError("Failed to initialize Realm: \(error)")
        }
    }
    
    private init() {
        configureRealm()
    }
    
    private func configureRealm() {
        var config = Realm.Configuration.defaultConfiguration
        config.schemaVersion = 1
        config.migrationBlock = { migration, oldSchemaVersion in
            if oldSchemaVersion < 1 {
                // Handle migration if needed
            }
        }
        
        Realm.Configuration.defaultConfiguration = config
        print("✅ Realm configured with schema version: \(config.schemaVersion)")
    }
    
    // MARK: - CRUD Operations
    
    func save<T: Object>(_ object: T) async {
        do {
            try realm.write {
                realm.add(object, update: .modified)
            }
        } catch {
            print("Failed to save object: \(error)")
        }
    }
    
    func save<T: Object>(_ objects: [T]) async {
        do {
            try realm.write {
                realm.add(objects, update: .modified)
            }
        } catch {
            print("Failed to save objects: \(error)")
        }
    }
    
    func fetch<T: Object>(_ type: T.Type) async -> Results<T> {
        return realm.objects(type)
    }
    
    func fetch<T: Object>(_ type: T.Type, predicate: NSPredicate) async -> Results<T> {
        return realm.objects(type).filter(predicate)
    }
    
    func fetchFirst<T: Object>(_ type: T.Type, predicate: NSPredicate? = nil) async -> T? {
        if let predicate = predicate {
            return realm.objects(type).filter(predicate).first
        } else {
            return realm.objects(type).first
        }
    }
    
    func update<T: Object>(_ type: T.Type, primaryKey: Any, updates: @escaping (T) -> Void) async {
        guard let object = realm.object(ofType: type, forPrimaryKey: primaryKey) else {
            print("Object not found for update")
            return
        }
        
        do {
            try realm.write {
                updates(object)
            }
        } catch {
            print("Failed to update object: \(error)")
        }
    }
    
    func delete<T: Object>(_ object: T) async {
        do {
            try realm.write {
                realm.delete(object)
            }
        } catch {
            print("Failed to delete object: \(error)")
        }
    }
    
    func delete<T: Object>(_ objects: Results<T>) async {
        do {
            try realm.write {
                realm.delete(objects)
            }
        } catch {
            print("Failed to delete objects: \(error)")
        }
    }
    
    func deleteAll() async {
        do {
            try realm.write {
                realm.deleteAll()
            }
        } catch {
            print("Failed to delete all objects: \(error)")
        }
    }
    
    // MARK: - Specific Health Data Operations
    
    func getTodaysHealthData() async -> HealthDataEntry? {
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        
        let predicate = NSPredicate(format: "date >= %@ AND date < %@", today as NSDate, tomorrow as NSDate)
        return await fetchFirst(HealthDataEntry.self, predicate: predicate)
    }
    
    func getWeeklyHealthData() async -> Results<HealthDataEntry> {
        let weekStart = Date().startOfWeek()
        let weekEnd = Date().endOfWeek()
        
        let predicate = NSPredicate(format: "date >= %@ AND date <= %@", weekStart as NSDate, weekEnd as NSDate)
        return await fetch(HealthDataEntry.self, predicate: predicate)
    }
    
    func getHealthDataForDateRange(from startDate: Date, to endDate: Date) async -> Results<HealthDataEntry> {
        let predicate = NSPredicate(format: "date >= %@ AND date <= %@", startDate as NSDate, endDate as NSDate)
        return await fetch(HealthDataEntry.self, predicate: predicate)
    }
    
    func getCurrentDailyGoal() async -> DailyGoal? {
        // Get the most recent daily goal (not filtered by date)
        let allGoals = await fetch(DailyGoal.self)
        let mostRecent = allGoals.sorted(byKeyPath: "date", ascending: false).first
        
        if let goal = mostRecent {
            print("📊 Found saved daily goal in Realm: \(goal.stepGoal)")
        } else {
            print("⚠️ No daily goal found in Realm")
        }
        
        return mostRecent
    }
    
    func getCurrentWeeklyProgress() async -> WeeklyProgress? {
        // Get the most recent weekly progress (not filtered by specific week)
        let allProgress = await fetch(WeeklyProgress.self)
        let mostRecent = allProgress.sorted(byKeyPath: "weekStartDate", ascending: false).first
        
        if let progress = mostRecent {
            print("📊 Found saved weekly goal in Realm: \(progress.weeklyGoal)")
        } else {
            print("⚠️ No weekly goal found in Realm")
        }
        
        return mostRecent
    }
    
    func getRecentAchievements(limit: Int = 10) async -> [Achievement] {
        let achievements = await fetch(Achievement.self)
        return Array(achievements.sorted(byKeyPath: "dateEarned", ascending: false).prefix(limit))
    }
    
    func getAchievementsByCategory(_ category: String) async -> Results<Achievement> {
        let predicate = NSPredicate(format: "category == %@", category)
        return await fetch(Achievement.self, predicate: predicate)
    }
    
    // MARK: - Statistics and Analytics
    
    func getAverageStepsForPeriod(days: Int) async -> Double {
        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let healthData = await getHealthDataForDateRange(from: startDate, to: Date())
        
        guard !healthData.isEmpty else { return 0.0 }
        
        let totalSteps = healthData.reduce(0) { $0 + $1.steps }
        return Double(totalSteps) / Double(healthData.count)
    }
    
    func getTotalStepsForPeriod(days: Int) async -> Int {
        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let healthData = await getHealthDataForDateRange(from: startDate, to: Date())
        
        return healthData.reduce(0) { $0 + $1.steps }
    }
    
    func getGoalAchievementRate(days: Int) async -> Double {
        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let healthData = await getHealthDataForDateRange(from: startDate, to: Date())
        
        guard !healthData.isEmpty else { return 0.0 }
        
        let dailyGoal = await getCurrentDailyGoal()?.stepGoal ?? 10000
        let achievedDays = healthData.filter { $0.steps >= dailyGoal }.count
        
        return Double(achievedDays) / Double(healthData.count) * 100.0
    }
    
    // MARK: - Data Cleanup
    
    func cleanupOldData(olderThanDays days: Int) async {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let predicate = NSPredicate(format: "date < %@", cutoffDate as NSDate)
        
        let oldHealthData = await fetch(HealthDataEntry.self, predicate: predicate)
        await delete(oldHealthData)
        
        let oldWeeklyProgress = await fetch(WeeklyProgress.self, predicate: NSPredicate(format: "weekStartDate < %@", cutoffDate as NSDate))
        await delete(oldWeeklyProgress)
    }
    
    // MARK: - Backup and Restore
    
    func exportHealthData() async -> [String: Any] {
        let healthData = await fetch(HealthDataEntry.self)
        let achievements = await fetch(Achievement.self)
        let goals = await fetch(DailyGoal.self)
        
        return [
            "healthData": Array(healthData.map { $0.dictionaryRepresentation() }),
            "achievements": Array(achievements.map { $0.dictionaryRepresentation() }),
            "goals": Array(goals.map { $0.dictionaryRepresentation() }),
            "exportDate": Date().timeIntervalSince1970
        ]
    }
}

// MARK: - Extensions for Dictionary Representation

extension HealthDataEntry {
    func dictionaryRepresentation() -> [String: Any] {
        return [
            "id": id,
            "date": date.timeIntervalSince1970,
            "steps": steps,
            "heartRate": heartRate,
            "activeEnergy": activeEnergy,
            "sleepHours": sleepHours,
            "deviceName": deviceName,
            "syncedFromHealthKit": syncedFromHealthKit
        ]
    }
}

extension Achievement {
    func dictionaryRepresentation() -> [String: Any] {
        return [
            "id": id,
            "title": title,
            "description": achievementDescription,
            "dateEarned": dateEarned.timeIntervalSince1970,
            "iconName": iconName,
            "category": category
        ]
    }
}

extension DailyGoal {
    func dictionaryRepresentation() -> [String: Any] {
        return [
            "id": id,
            "date": date.timeIntervalSince1970,
            "stepGoal": stepGoal,
            "activeEnergyGoal": activeEnergyGoal,
            "achieved": achieved
        ]
    }
}
