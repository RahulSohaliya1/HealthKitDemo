import Foundation
import HealthKit
import Combine
import UIKit

class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    
    @Published var isAuthorized = false
    
    private let healthStore = HKHealthStore()
    private var observerQueries: [HKObserverQuery] = []
    
    private init() {
        checkAuthorizationStatus()
    }
    
    // MARK: - Authorization
    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.healthDataNotAvailable
        }
        
        let typesToRead: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .flightsClimbed)!
        ]
        
        let typesToWrite: Set<HKSampleType> = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]
        
        try await healthStore.requestAuthorization(toShare: typesToWrite, read: typesToRead)
        
        await MainActor.run {
            self.isAuthorized = true
        }
        
        setupObserverQueries()
    }
    
    private func checkAuthorizationStatus() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        
        let stepType = HKObjectType.quantityType(forIdentifier: .stepCount)!
        let authStatus = healthStore.authorizationStatus(for: stepType)
        
        DispatchQueue.main.async {
            // Check both read and write authorization
            let readStatus = authStatus
            let writeStatus = self.healthStore.authorizationStatus(for: stepType)
            self.isAuthorized = (readStatus == .sharingAuthorized || readStatus == .sharingDenied) && writeStatus == .sharingAuthorized
        }
    }
    
    // MARK: - Data Fetching
    func fetchTodaysHealthData() async throws -> HealthMetrics {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        
        async let steps = fetchSteps(from: startOfDay, to: now)
        async let heartRate = fetchLatestHeartRate()
        async let activeEnergy = fetchActiveEnergy(from: startOfDay, to: now)
        async let sleepHours = fetchSleepHours(from: startOfDay, to: now)
        
        let results = try await (steps, heartRate, activeEnergy, sleepHours)
        
        return HealthMetrics(
            steps: results.0,
            heartRate: results.1,
            activeEnergy: results.2,
            sleepHours: results.3,
            date: now,
            deviceName: await getDeviceName()
        )
    }
    
    func fetchWeeklyHealthData() async throws -> [HealthMetrics] {
        return try await fetchHealthDataForDays(7)
    }
    
    func fetchMonthlyHealthData() async throws -> [HealthMetrics] {
        return try await fetchHealthDataForDays(30)
    }
    
    func fetchThreeMonthHealthData() async throws -> [HealthMetrics] {
        // For 3 months, aggregate by week to avoid too many data points
        let calendar = Calendar.current
        let now = Date()
        let startDate = calendar.date(byAdding: .day, value: -90, to: now) ?? now
        
        var weeklyData: [HealthMetrics] = []
        let weeks = 13 // Approximately 13 weeks in 3 months
        
        for i in 0..<weeks {
            let weekStart = calendar.date(byAdding: .weekOfYear, value: -weeks + i + 1, to: now) ?? now
            let weekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) ?? weekStart
            
            async let steps = fetchSteps(from: weekStart, to: weekEnd)
            async let heartRate = fetchAverageHeartRate(from: weekStart, to: weekEnd)
            async let activeEnergy = fetchActiveEnergy(from: weekStart, to: weekEnd)
            async let sleepHours = fetchSleepHours(from: weekStart, to: weekEnd)
            
            let results = try await (steps, heartRate, activeEnergy, sleepHours)
            
            let weekMetrics = HealthMetrics(
                steps: results.0,
                heartRate: results.1,
                activeEnergy: results.2,
                sleepHours: results.3,
                date: weekStart,
                deviceName: await getDeviceName()
            )
            
            weeklyData.append(weekMetrics)
        }
        
        return weeklyData
    }
    
    func fetchHealthDataForDays(_ days: Int) async throws -> [HealthMetrics] {
        let calendar = Calendar.current
        let now = Date()
        let startDate = calendar.date(byAdding: .day, value: -days + 1, to: now) ?? now
        
        var healthData: [HealthMetrics] = []
        
        for i in 0..<days {
            let dayStart = calendar.date(byAdding: .day, value: i, to: startDate)!
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!
            
            async let steps = fetchSteps(from: dayStart, to: dayEnd)
            async let heartRate = fetchAverageHeartRate(from: dayStart, to: dayEnd)
            async let activeEnergy = fetchActiveEnergy(from: dayStart, to: dayEnd)
            async let sleepHours = fetchSleepHours(from: dayStart, to: dayEnd)
            
            let results = try await (steps, heartRate, activeEnergy, sleepHours)
            
            let dayMetrics = HealthMetrics(
                steps: results.0,
                heartRate: results.1,
                activeEnergy: results.2,
                sleepHours: results.3,
                date: dayStart,
                deviceName: await getDeviceName()
            )
            
            healthData.append(dayMetrics)
        }
        
        return healthData
    }
    
    // MARK: - Individual Data Fetchers
    private func fetchSteps(from startDate: Date, to endDate: Date) async throws -> Int {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            throw HealthKitError.invalidType
        }
        
        // Use empty options instead of .strictStartDate to be more lenient with date ranges
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                // Handle errors gracefully - return 0 if no data available
                if let error = error {
                    // Only log if it's not a "no data" error (which is expected)
                    let errorDescription = error.localizedDescription
                    if !errorDescription.contains("No data available") {
                        print("⚠️ HealthKit query error for steps: \(errorDescription)")
                    }
                    continuation.resume(returning: 0)
                    return
                }
                
                let steps = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                continuation.resume(returning: Int(steps))
            }
            
            healthStore.execute(query)
        }
    }
    
    private func fetchLatestHeartRate() async throws -> Double {
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            throw HealthKitError.invalidType
        }
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: heartRateType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: 0.0)
                    return
                }
                
                let heartRate = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
                continuation.resume(returning: heartRate)
            }
            
            healthStore.execute(query)
        }
    }
    
    private func fetchAverageHeartRate(from startDate: Date, to endDate: Date) async throws -> Double {
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            throw HealthKitError.invalidType
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: heartRateType,
                quantitySamplePredicate: predicate,
                options: .discreteAverage
            ) { _, result, error in
                // Handle errors gracefully - return 0 if no data available
                if let error = error {
                    // Only log if it's not a "no data" error (which is expected)
                    let errorDescription = error.localizedDescription
                    if !errorDescription.contains("No data available") {
                        print("⚠️ HealthKit query error for heart rate: \(errorDescription)")
                    }
                    continuation.resume(returning: 0.0)
                    return
                }
                
                let avgHeartRate = result?.averageQuantity()?.doubleValue(for: HKUnit(from: "count/min")) ?? 0
                continuation.resume(returning: avgHeartRate)
            }
            
            healthStore.execute(query)
        }
    }
    
    private func fetchActiveEnergy(from startDate: Date, to endDate: Date) async throws -> Double {
        guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else {
            throw HealthKitError.invalidType
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: energyType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                // Handle errors gracefully - return 0 if no data available
                if let error = error {
                    // Only log if it's not a "no data" error (which is expected)
                    let errorDescription = error.localizedDescription
                    if !errorDescription.contains("No data available") {
                        print("⚠️ HealthKit query error for active energy: \(errorDescription)")
                    }
                    continuation.resume(returning: 0.0)
                    return
                }
                
                let energy = result?.sumQuantity()?.doubleValue(for: HKUnit.kilocalorie()) ?? 0
                continuation.resume(returning: energy)
            }
            
            healthStore.execute(query)
        }
    }
    
    private func fetchSleepHours(from startDate: Date, to endDate: Date) async throws -> Double {
        guard let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else {
            throw HealthKitError.invalidType
        }
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                // Handle errors gracefully - return 0 if no data available
                if let error = error {
                    // Only log if it's not a "no data" error (which is expected)
                    let errorDescription = error.localizedDescription
                    if !errorDescription.contains("No data available") {
                        print("⚠️ HealthKit query error for sleep: \(errorDescription)")
                    }
                    continuation.resume(returning: 0.0)
                    return
                }
                
                guard let sleepSamples = samples as? [HKCategorySample] else {
                    continuation.resume(returning: 0.0)
                    return
                }
                
                let totalSleepTime = sleepSamples.reduce(0.0) { total, sample in
                    if sample.value == HKCategoryValueSleepAnalysis.inBed.rawValue ||
                       sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue {
                        return total + sample.endDate.timeIntervalSince(sample.startDate)
                    }
                    return total
                }
                
                let sleepHours = totalSleepTime / 3600.0 // Convert seconds to hours
                continuation.resume(returning: sleepHours)
            }
            
            healthStore.execute(query)
        }
    }
    
    // MARK: - Device Management
    func getConnectedDevices() async -> [String] {
        guard HKHealthStore.isHealthDataAvailable() else {
            return []
        }
        
        var deviceSet = Set<String>()
        
        // Always include current device with full name
        let currentDevice = getCurrentDeviceName()
        deviceSet.insert(currentDevice)
        print("📱 Current device full name: \(currentDevice)")
        print("📱 UIDevice.current.name: \(UIDevice.current.name)")
        print("📱 UIDevice.current.model: \(UIDevice.current.model)")
        
        // Query for step count sources to find connected peripherals
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            return Array(deviceSet)
        }
        
        // Get sources that have contributed step data in the last 3 days
        let calendar = Calendar.current
        let endDate = Date()
        let startDate = calendar.date(byAdding: .day, value: -3, to: endDate) ?? endDate
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        // List of system/app sources to exclude
        let excludedSources: Set<String> = [
            "Health",
            "HealthKit",
            "HealthApp",
            "HealthKitDemo",
            "HealthKitDemoApp",
            "iOS",
            "watchOS"
        ]
        
        let stepSources = await withCheckedContinuation { continuation in
            let query = HKSourceQuery(sampleType: stepType, samplePredicate: predicate) { _, sources, error in
                guard let sources = sources, error == nil else {
                    print("⚠️ No sources found for step data")
                    continuation.resume(returning: [])
                    return
                }
                
                print("🔍 Found \(sources.count) sources for step data")
                var foundDevices: [String] = []
                
                // Extract device names from sources, filtering out system/app sources
                for source in sources {
                    let sourceName = source.name.trimmingCharacters(in: .whitespaces)
                    print("  - Source: \(sourceName)")
                    
                    // Skip empty names
                    guard !sourceName.isEmpty else { continue }
                    
                    // Skip excluded system/app sources (case-insensitive)
                    let lowercasedName = sourceName.lowercased()
                    let isExcluded = excludedSources.contains { excluded in
                        lowercasedName.contains(excluded.lowercased())
                    }
                    
                    if !isExcluded && self.isPhysicalDevice(sourceName) {
                        print("  ✅ Added device: \(sourceName)")
                        foundDevices.append(sourceName)
                    } else {
                        print("  ❌ Excluded: \(sourceName)")
                    }
                }
                
                continuation.resume(returning: foundDevices)
            }
            
            healthStore.execute(query)
        }
        
        // DON'T add other iCloud-synced devices (other iPhones, iPads from same account)
        // Only add devices that are physically paired with this device
        
        // Check for Apple Watch ONLY if it's paired with THIS device
        let isWatchPaired = await checkForPairedAppleWatch()
        if isWatchPaired {
            deviceSet.insert("Apple Watch")
            print("⌚ Apple Watch is paired with this device")
        } else {
            print("⌚ No Apple Watch paired with this device")
        }
        
        let sortedDevices = Array(deviceSet).sorted()
        print("📱 Final connected devices list (locally paired only): \(sortedDevices)")
        return sortedDevices
    }
    
    private func checkForPairedAppleWatch() async -> Bool {
        // Apple Watch only syncs data when it's paired with THIS device
        // Check for RECENT heart rate data (last 24 hours) which indicates active pairing
        
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            return false
        }
        
        // Check for heart rate data from the last 24 hours only
        // This ensures we only detect Watch if it's actively paired NOW
        let calendar = Calendar.current
        let endDate = Date()
        let startDate = calendar.date(byAdding: .hour, value: -24, to: endDate) ?? endDate
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])
        
        return await withCheckedContinuation { continuation in
            let query = HKSourceQuery(sampleType: heartRateType, samplePredicate: predicate) { _, sources, error in
                guard let sources = sources, error == nil else {
                    continuation.resume(returning: false)
                    return
                }
                
                print("🔍 Checking for paired Apple Watch (heart rate from last 24h)...")
                
                // Check if any source is from Apple Watch
                let hasWatch = sources.contains { source in
                    let name = source.name.lowercased()
                    // Apple Watch sources typically contain "watch" in the name
                    let isWatch = name.contains("watch") || name.contains("apple watch")
                    if isWatch {
                        print("  ✅ Found recent Watch data from: \(source.name)")
                    }
                    return isWatch
                }
                
                continuation.resume(returning: hasWatch)
            }
            
            self.healthStore.execute(query)
        }
    }
    
    private func getCurrentDeviceName() -> String {
        // Get the current device's information
        let device = UIDevice.current
        let userDeviceName = device.name // User's custom device name
        let modelName = device.model // "iPhone", "iPad", etc.
        let systemName = device.systemName // "iOS", "iPadOS"
        let systemVersion = device.systemVersion // "17.0", etc.
        
        print("🔍 Device name from UIDevice: '\(userDeviceName)'")
        print("🔍 Device model from UIDevice: '\(modelName)'")
        print("🔍 System: \(systemName) \(systemVersion)")
        
        // Get device model identifier (like "iPhone12,1" for iPhone 11)
        let deviceModel = getDeviceModelIdentifier()
        let readableModel = getReadableDeviceName(from: deviceModel)
        
        print("🔍 Device model identifier: '\(deviceModel)'")
        print("🔍 Readable model name: '\(readableModel)'")
        
        // If user has set a custom name and it's different from just "iPhone" or "iPad"
        if !userDeviceName.isEmpty && userDeviceName != modelName && userDeviceName != "iPhone" && userDeviceName != "iPad" {
            return userDeviceName
        }
        
        // Otherwise, use the readable model name (e.g., "iPhone XR", "iPad Pro")
        return readableModel.isEmpty ? modelName : readableModel
    }
    
    private func getDeviceModelIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let modelCode = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(validatingUTF8: $0) ?? ""
            }
        }
        return modelCode
    }
    
    private func getReadableDeviceName(from identifier: String) -> String {
        // Map device identifiers to readable names
        switch identifier {
        // iPhone Models
        case "iPhone10,3", "iPhone10,6": return "iPhone X"
        case "iPhone11,2": return "iPhone XS"
        case "iPhone11,4", "iPhone11,6": return "iPhone XS Max"
        case "iPhone11,8": return "iPhone XR"
        case "iPhone12,1": return "iPhone 11"
        case "iPhone12,3": return "iPhone 11 Pro"
        case "iPhone12,5": return "iPhone 11 Pro Max"
        case "iPhone13,1": return "iPhone 12 mini"
        case "iPhone13,2": return "iPhone 12"
        case "iPhone13,3": return "iPhone 12 Pro"
        case "iPhone13,4": return "iPhone 12 Pro Max"
        case "iPhone14,2": return "iPhone 13 Pro"
        case "iPhone14,3": return "iPhone 13 Pro Max"
        case "iPhone14,4": return "iPhone 13 mini"
        case "iPhone14,5": return "iPhone 13"
        case "iPhone14,6": return "iPhone SE (3rd generation)"
        case "iPhone14,7": return "iPhone 14"
        case "iPhone14,8": return "iPhone 14 Plus"
        case "iPhone15,2": return "iPhone 14 Pro"
        case "iPhone15,3": return "iPhone 14 Pro Max"
        case "iPhone15,4": return "iPhone 15"
        case "iPhone15,5": return "iPhone 15 Plus"
        case "iPhone16,1": return "iPhone 15 Pro"
        case "iPhone16,2": return "iPhone 15 Pro Max"
        
        // iPad Models
        case "iPad6,11", "iPad6,12": return "iPad (5th generation)"
        case "iPad7,5", "iPad7,6": return "iPad (6th generation)"
        case "iPad7,11", "iPad7,12": return "iPad (7th generation)"
        case "iPad11,6", "iPad11,7": return "iPad (8th generation)"
        case "iPad12,1", "iPad12,2": return "iPad (9th generation)"
        case "iPad13,18", "iPad13,19": return "iPad (10th generation)"
        case "iPad8,1", "iPad8,2", "iPad8,3", "iPad8,4": return "iPad Pro 11-inch (3rd generation)"
        case "iPad8,5", "iPad8,6", "iPad8,7", "iPad8,8": return "iPad Pro 12.9-inch (3rd generation)"
        case "iPad8,9", "iPad8,10": return "iPad Pro 11-inch (4th generation)"
        case "iPad8,11", "iPad8,12": return "iPad Pro 12.9-inch (4th generation)"
        case "iPad13,4", "iPad13,5", "iPad13,6", "iPad13,7": return "iPad Pro 11-inch (5th generation)"
        case "iPad13,8", "iPad13,9", "iPad13,10", "iPad13,11": return "iPad Pro 12.9-inch (5th generation)"
        case "iPad14,3", "iPad14,4": return "iPad Pro 11-inch (6th generation)"
        case "iPad14,5", "iPad14,6": return "iPad Pro 12.9-inch (6th generation)"
        case "iPad11,1", "iPad11,2": return "iPad mini (5th generation)"
        case "iPad14,1", "iPad14,2": return "iPad mini (6th generation)"
        case "iPad13,1", "iPad13,2": return "iPad Air (4th generation)"
        case "iPad13,16", "iPad13,17": return "iPad Air (5th generation)"
        
        // Simulator
        case "i386", "x86_64", "arm64":
            return "iPhone Simulator"
        
        default:
            // If not found, return the model or a generic name
            return UIDevice.current.model
        }
    }
    
    
    private func isPhysicalDevice(_ sourceName: String) -> Bool {
        let lowercased = sourceName.lowercased()
        
        // Check for common device patterns
        let devicePatterns = [
            "iphone",
            "ipad",
            "apple watch",
            "watch",
            "ipod",
        ]
        
        // If it contains a device pattern, it's likely a physical device
        for pattern in devicePatterns {
            if lowercased.contains(pattern) {
                return true
            }
        }
        
        // Check if it looks like a device model (contains numbers or specific patterns)
        // Device models often have patterns like "iPhone 14 Pro", "Apple Watch Series 8", etc.
        let modelPattern = #"^[A-Za-z\s]+\s*\d+"#
        if let _ = sourceName.range(of: modelPattern, options: .regularExpression) {
            return true
        }
        
        // Default to false to be more restrictive
        return false
    }
    
    
    private func getDeviceName() async -> String {
        // For metrics saved to Realm, use the current device's full name
        return getCurrentDeviceName()
    }
    
    // MARK: - Observer Queries
    private func setupObserverQueries() {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return }
        
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { _, _, error in
            if let error = error {
                print("Observer query error: \(error.localizedDescription)")
                return
            }
            
            // Notify that new data is available
            NotificationCenter.default.post(name: .healthDataUpdated, object: nil)
        }
        
        healthStore.execute(query)
        observerQueries.append(query)
        
        // Enable background delivery
        healthStore.enableBackgroundDelivery(for: stepType, frequency: .immediate) { success, error in
            if let error = error {
                print("Background delivery error: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Manual Data Entry
    func saveSteps(_ steps: Int, date: Date = Date()) async throws {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else {
            throw HealthKitError.invalidType
        }
        
        // Check write authorization
        let authStatus = healthStore.authorizationStatus(for: stepType)
        print("🔍 Write authorization status: \(authStatus.rawValue)")
        
        guard authStatus == .sharingAuthorized else {
            print("❌ Write authorization denied. Status: \(authStatus.rawValue)")
            throw HealthKitError.authorizationDenied
        }
        
        // Create a time range for the sample - use a recent time window (last 5 minutes)
        // This ensures the steps are counted in today's total but as a distinct entry
        let calendar = Calendar.current
        let endDate = date
        let startOfDay = calendar.startOfDay(for: date)
        
        // Use a 5-minute window ending now, but ensure it's within today
        let startDate = calendar.date(byAdding: .minute, value: -5, to: endDate) ?? endDate.addingTimeInterval(-300)
        let finalStart = max(startDate, startOfDay)
        let finalEnd = endDate
        
        // Ensure at least 1 minute difference
        let timeDifference = finalEnd.timeIntervalSince(finalStart)
        let adjustedStart = timeDifference < 60 ? finalEnd.addingTimeInterval(-60) : finalStart
        let finalStartAdjusted = max(adjustedStart, startOfDay)
        
        print("💾 Saving \(steps) steps to HealthKit (from \(finalStartAdjusted) to \(finalEnd))")
        
        // Create metadata to identify this as a manual entry
        let metadata: [String: Any] = [
            HKMetadataKeyWasUserEntered: true,
            "HKSourceName": "HealthKitDemo"
        ]
        
        let quantity = HKQuantity(unit: HKUnit.count(), doubleValue: Double(steps))
        let sample = HKQuantitySample(
            type: stepType,
            quantity: quantity,
            start: finalStartAdjusted,
            end: finalEnd,
            metadata: metadata
        )
        
        do {
            try await healthStore.save(sample)
            print("✅ Successfully saved \(steps) steps to HealthKit")
            
            // Post notification that data was updated
            NotificationCenter.default.post(name: .healthDataUpdated, object: nil)
        } catch {
            print("❌ Failed to save to HealthKit: \(error)")
            throw error
        }
    }
}

// MARK: - Notifications
extension Notification.Name {
    static let healthDataUpdated = Notification.Name("healthDataUpdated")
}
