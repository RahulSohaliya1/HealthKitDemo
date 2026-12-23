//
//  Enums.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import Foundation
import SwiftUI

enum TrendDirection {
    case up, down, neutral
    
    var icon: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .neutral: return "minus"
        }
    }
    
    var color: Color {
        switch self {
        case .up: return .green
        case .down: return .red
        case .neutral: return .secondary
        }
    }
}

enum TimeRange: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case threeMonths = "3 Months"
    
    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .threeMonths: return 90
        }
    }
}

enum HealthMetric: String, CaseIterable {
    case steps = "Steps"
    case heartRate = "Heart Rate"
    case activeEnergy = "Active Energy"
    case sleep = "Sleep"
    
    var icon: String {
        switch self {
        case .steps: return "figure.walk"
        case .heartRate: return "heart.fill"
        case .activeEnergy: return "flame.fill"
        case .sleep: return "moon.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .steps: return .blue
        case .heartRate: return .red
        case .activeEnergy: return .orange
        case .sleep: return .purple
        }
    }
    
    var unit: String {
        switch self {
        case .steps: return "steps"
        case .heartRate: return "BPM"
        case .activeEnergy: return "kcal"
        case .sleep: return "hours"
        }
    }
}

enum ExportFormat: String, CaseIterable {
    case json = "JSON"
    case csv = "CSV"
    
    var fileExtension: String {
        switch self {
        case .json: return ".json"
        case .csv: return ".csv"
        }
    }
}

enum DateRange: String, CaseIterable {
    case week = "Last Week"
    case month = "Last Month"
    case threeMonths = "Last 3 Months"
    case all = "All Time"
}

enum PermissionStatus {
    case authorized
    case denied
    case notDetermined
    
    var color: Color {
        switch self {
        case .authorized: return .green
        case .denied: return .red
        case .notDetermined: return .orange
        }
    }
    
    var icon: String {
        switch self {
        case .authorized: return "checkmark.circle.fill"
        case .denied: return "xmark.circle.fill"
        case .notDetermined: return "questionmark.circle.fill"
        }
    }
    
    var text: String {
        switch self {
        case .authorized: return "Authorized"
        case .denied: return "Denied"
        case .notDetermined: return "Not Set"
        }
    }
}

// MARK: - Error Handling
enum HealthKitError: Error, LocalizedError {
    case healthDataNotAvailable
    case invalidType
    case authorizationDenied
    case dataNotFound
    
    var errorDescription: String? {
        switch self {
        case .healthDataNotAvailable:
            return "Health data is not available on this device"
        case .invalidType:
            return "Invalid health data type"
        case .authorizationDenied:
            return "HealthKit authorization was denied"
        case .dataNotFound:
            return "No health data found"
        }
    }
}
