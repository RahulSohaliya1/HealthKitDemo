//
//  ContentView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 30/07/25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var selectedTab = 0
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    
    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                // iPad: Use sidebar navigation
                iPadLayout
            } else {
                // iPhone: Use tab bar navigation
                iPhoneLayout
            }
        }
        .onAppear {
            healthViewModel.requestHealthKitPermissions()
        }
    }
    
    // MARK: - iPhone Layout
    private var iPhoneLayout: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Dashboard")
                }
                .tag(0)
            
            StepCounterView()
                .tabItem {
                    Image(systemName: "figure.walk")
                    Text("Steps")
                }
                .tag(1)
            
            WeeklyProgressView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Progress")
                }
                .tag(2)
            
            PermissionsView()
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(3)
        }
        .accentColor(.blue)
    }
    
    // MARK: - iPad Layout
    private var iPadLayout: some View {
        NavigationSplitView {
            // Sidebar
            List {
                Button(action: { selectedTab = 0 }) {
                    Label("Dashboard", systemImage: "house.fill")
                        .foregroundColor(selectedTab == 0 ? .blue : .primary)
                }
                .listRowBackground(selectedTab == 0 ? Color.blue.opacity(0.1) : Color.clear)
                
                Button(action: { selectedTab = 1 }) {
                    Label("Steps", systemImage: "figure.walk")
                        .foregroundColor(selectedTab == 1 ? .blue : .primary)
                }
                .listRowBackground(selectedTab == 1 ? Color.blue.opacity(0.1) : Color.clear)
                
                Button(action: { selectedTab = 2 }) {
                    Label("Progress", systemImage: "chart.bar.fill")
                        .foregroundColor(selectedTab == 2 ? .blue : .primary)
                }
                .listRowBackground(selectedTab == 2 ? Color.blue.opacity(0.1) : Color.clear)
                
                Button(action: { selectedTab = 3 }) {
                    Label("Settings", systemImage: "gear")
                        .foregroundColor(selectedTab == 3 ? .blue : .primary)
                }
                .listRowBackground(selectedTab == 3 ? Color.blue.opacity(0.1) : Color.clear)
            }
            .navigationTitle("HealthKit Demo")
            .navigationBarTitleDisplayMode(.large)
        } detail: {
            // Detail view based on selection
            Group {
                switch selectedTab {
                case 0:
                    DashboardView()
                case 1:
                    StepCounterView()
                case 2:
                    WeeklyProgressView()
                case 3:
                    PermissionsView()
                default:
                    DashboardView()
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(HealthViewModel())
}
