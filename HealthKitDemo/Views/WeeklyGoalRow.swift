//
//  WeeklyGoalRow.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct WeeklyGoalRow: View {
    let title: String
    let current: Int
    let goal: Int
    let color: Color
    let unit: String
    
    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(current) / Double(goal), 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                
                Spacer()
                
                Text("\(current)/\(goal) \(unit)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            ProgressBarView(
                title: "",
                current: current,
                goal: goal,
                color: color,
                showPercentage: false
            )
        }
    }
}
