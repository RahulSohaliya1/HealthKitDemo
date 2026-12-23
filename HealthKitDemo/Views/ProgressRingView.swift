//
//  ProgressRingView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct ProgressRingView: View {
    let progress: Double
    let title: String
    let subtitle: String
    let color: Color
    let size: CGFloat
    let lineWidth: CGFloat
    
    init(progress: Double, title: String, subtitle: String, color: Color, size: CGFloat = 100, lineWidth: CGFloat = 8) {
        self.progress = progress
        self.title = title
        self.subtitle = subtitle
        self.color = color
        self.size = size
        self.lineWidth = lineWidth
    }
    
    var body: some View {
        ZStack {
            // Background circle
            Circle()
                .stroke(Color(.systemGray5), lineWidth: lineWidth)
                .frame(width: size, height: size)
            
            // Progress circle
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [color.opacity(0.6), color, color.opacity(0.8)],
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 1.5), value: progress)
            
            // Center content
            if !title.isEmpty || !subtitle.isEmpty {
                VStack(spacing: 2) {
                    if !title.isEmpty {
                        Text(title)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                    
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Completion indicator
            if progress >= 1.0 {
//                Image(systemName: "checkmark")
//                    .font(.title2)
//                    .fontWeight(.bold)
//                    .foregroundColor(color)
//                    .scaleEffect(1.2)
//                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: progress)
            }
        }
    }
}
