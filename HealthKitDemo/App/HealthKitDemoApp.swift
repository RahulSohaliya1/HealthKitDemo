//
//  HealthKitDemoApp.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 30/07/25.
//

import BackgroundTasks
import SwiftUI

@main
struct HealthKitDemoApp: App {
    
    @StateObject private var healthViewModel = HealthViewModel()
    
    init() {
        BackgroundSyncManager.shared.registerBackgroundTasks()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(healthViewModel)

        }
    }
}


//init() {
//    BGTaskScheduler.shared.register(
//        forTaskWithIdentifier: "com.prodev.app.HealthKitDemo.backgroundSync",
//        using: nil
//    ) { task in
//        BackgroundSyncManager.shared.handleBackgroundSync(task: task as! BGAppRefreshTask)
//    }
//}
//
//.onAppear {
//    BackgroundSyncManager.shared.startBackgroundSync()
//}
