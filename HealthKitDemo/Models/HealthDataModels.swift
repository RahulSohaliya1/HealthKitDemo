import Foundation
import RealmSwift
import HealthKit

// MARK: - Realm Models

class HealthDataEntry: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var date = Date()
    @Persisted var steps: Int = 0
    @Persisted var heartRate: Double = 0.0
    @Persisted var activeEnergy: Double = 0.0
    @Persisted var sleepHours: Double = 0.0
    @Persisted var deviceName: String = ""
    @Persisted var syncedFromHealthKit: Bool = false
    
    override static func primaryKey() -> String? {
        return "id"
    }
    
    convenience init(steps: Int, heartRate: Double = 0.0, activeEnergy: Double = 0.0, sleepHours: Double = 0.0, deviceName: String = "", syncedFromHealthKit: Bool = false) {
        self.init()
        self.steps = steps
        self.heartRate = heartRate
        self.activeEnergy = activeEnergy
        self.sleepHours = sleepHours
        self.deviceName = deviceName
        self.syncedFromHealthKit = syncedFromHealthKit
    }
}

class DailyGoal: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var date = Date()
    @Persisted var stepGoal: Int = 10000
    @Persisted var activeEnergyGoal: Double = 400.0
    @Persisted var achieved: Bool = false
    
    override static func primaryKey() -> String? {
        return "id"
    }
    
    convenience init(stepGoal: Int = 10000, activeEnergyGoal: Double = 400.0) {
        self.init()
        self.stepGoal = stepGoal
        self.activeEnergyGoal = activeEnergyGoal
    }
}

class WeeklyProgress: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var weekStartDate = Date()
    @Persisted var totalSteps: Int = 0
    @Persisted var weeklyGoal: Int = 70000
    @Persisted var daysCompleted: Int = 0
    @Persisted var averageSteps: Double = 0.0
    
    override static func primaryKey() -> String? {
        return "id"
    }
    
    convenience init(weekStartDate: Date, totalSteps: Int = 0, weeklyGoal: Int = 70000) {
        self.init()
        self.weekStartDate = weekStartDate
        self.totalSteps = totalSteps
        self.weeklyGoal = weeklyGoal
    }
}

class Achievement: Object {
    @Persisted var id = UUID().uuidString
    @Persisted var title: String = ""
    @Persisted var achievementDescription: String = ""
    @Persisted var dateEarned = Date()
    @Persisted var iconName: String = ""
    @Persisted var category: String = ""
    
    override static func primaryKey() -> String? {
        return "id"
    }
    
    convenience init(title: String, description: String, iconName: String, category: String) {
        self.init()
        self.title = title
        self.achievementDescription = description
        self.iconName = iconName
        self.category = category
    }
}

// MARK: - Data Transfer Objects

struct HealthMetrics {
    let steps: Int
    let heartRate: Double
    let activeEnergy: Double
    let sleepHours: Double
    let date: Date
    let deviceName: String
    
    init(steps: Int = 0, heartRate: Double = 0.0, activeEnergy: Double = 0.0, sleepHours: Double = 0.0, date: Date = Date(), deviceName: String = "") {
        self.steps = steps
        self.heartRate = heartRate
        self.activeEnergy = activeEnergy
        self.sleepHours = sleepHours
        self.date = date
        self.deviceName = deviceName
    }
}

struct DailyStats {
    let date: Date
    let steps: Int
    let heartRate: Double
    let activeEnergy: Double
    let sleepHours: Double
    let goalAchieved: Bool
    let progressPercentage: Double
    
    init(date: Date, steps: Int, heartRate: Double = 0.0, activeEnergy: Double = 0.0, sleepHours: Double = 0.0, goalAchieved: Bool = false, progressPercentage: Double = 0.0) {
        self.date = date
        self.steps = steps
        self.heartRate = heartRate
        self.activeEnergy = activeEnergy
        self.sleepHours = sleepHours
        self.goalAchieved = goalAchieved
        self.progressPercentage = progressPercentage
    }
}

// MARK: - Extensions

extension Date {
    func startOfWeek() -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return calendar.date(from: components) ?? self
    }
    
    func endOfWeek() -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 6, to: startOfWeek()) ?? self
    }
    
    func startOfDay() -> Date {
        return Calendar.current.startOfDay(for: self)
    }
    
    func endOfDay() -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: startOfDay())?.addingTimeInterval(-1) ?? self
    }
}
