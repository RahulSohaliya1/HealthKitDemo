//
//  MultiProgressRingView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct MultiProgressRingView: View {
    let rings: [ProgressRingData]
    let size: CGFloat
    
    init(rings: [ProgressRingData], size: CGFloat = 120) {
        self.rings = rings
        self.size = size
    }
    
    var body: some View {
        ZStack {
            ForEach(Array(rings.enumerated()), id: \.offset) { index, ring in
                let ringSize = size - CGFloat(index * 20)
                let lineWidth: CGFloat = 6
                
                Circle()
                    .stroke(Color(.systemGray6), lineWidth: lineWidth)
                    .frame(width: ringSize, height: ringSize)
                
                Circle()
                    .trim(from: 0, to: ring.progress)
                    .stroke(ring.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: ringSize, height: ringSize)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1.0 + Double(index) * 0.2), value: ring.progress)
            }
            
            // Center content
            VStack(spacing: 4) {
                if let primaryRing = rings.first {
                    Text("\(Int(primaryRing.progress * 100))%")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Text("Complete")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}
