//
//  WeeklyAchievementCard.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct WeeklyAchievementCard: View {
    let achievement: Achievement
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: achievement.iconName)
                .font(.title2)
                .foregroundColor(.yellow)
            
            Spacer()
            
            Text(achievement.title)
                .font(.caption2)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 24)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}
