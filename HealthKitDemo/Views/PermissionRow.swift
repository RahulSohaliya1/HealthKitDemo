//
//  PermissionRow.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct PermissionRow: View {
    let title: String
    let icon: String
    let color: Color
    let status: PermissionStatus
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                
                Text(status.text)
                    .font(.caption)
                    .foregroundColor(status.color)
            }
            
            Spacer()
            
            Image(systemName: status.icon)
                .foregroundColor(status.color)
        }
        .padding(.vertical, 4)
    }
}
