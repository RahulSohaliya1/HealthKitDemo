//
//  DetailedProgressView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct DetailedProgressView: View {
    let timeRange: TimeRange
    let metric: HealthMetric
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Text("Detailed view for \(metric.rawValue) over \(timeRange.rawValue.lowercased())")
                        .font(.headline)
                        .padding()
                                        
                    Spacer()
                }
            }
            .navigationTitle("Detailed Progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
