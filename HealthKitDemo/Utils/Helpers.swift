//
//  Helpers.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

// MARK: - Helper Methods
var greetingTime: String {
    let hour = Calendar.current.component(.hour, from: Date())
    switch hour {
    case 0..<12: return "Morning 🌅"
    case 12..<17: return "Afternoon 🌞"
    default: return "Evening ⛅️"
    }
}

func deviceIcon(for device: String) -> String {
    let lowercased = device.lowercased()
    
    if lowercased.contains("watch") {
        return "applewatch"
    } else if lowercased.contains("iphone") {
        return "iphone"
    } else if lowercased.contains("ipad") {
        return "ipad"
    } else if lowercased.contains("ipod") {
        return "ipod"
    } else {
        // Default to showing device type based on model
        return "iphone" // Default icon for unrecognized devices
    }
}
