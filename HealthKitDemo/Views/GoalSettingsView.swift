//
//  GoalSettingsView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct GoalSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var dailyGoal: Double
    @State private var weeklyGoal: Double
    
    init() {
        _dailyGoal = State(initialValue: 10000)
        _weeklyGoal = State(initialValue: 70000)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Daily Goal") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Steps: \(Int(dailyGoal))")
                            .font(.headline)
                        
                        Slider(value: $dailyGoal, in: 1000...20000, step: 500)
                    }
                }
                
                Section("Weekly Goal") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Steps: \(Int(weeklyGoal))")
                            .font(.headline)
                        
                        Slider(value: $weeklyGoal, in: 10000...150000, step: 5000)
                    }
                }
            }
            .navigationTitle("Set Goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await healthViewModel.updateDailyGoal(Int(dailyGoal))
                            await healthViewModel.updateWeeklyGoal(Int(weeklyGoal))
                            dismiss()
                        }
                    }
                }
            }
        }
        .onAppear {
            dailyGoal = Double(healthViewModel.dailyGoal)
            weeklyGoal = Double(healthViewModel.weeklyGoal)
        }
    }
}
