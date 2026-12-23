import SwiftUI
import HealthKit
import StoreKit

struct PermissionsView: View {
    @EnvironmentObject var healthViewModel: HealthViewModel
    @StateObject private var backgroundSyncManager = BackgroundSyncManager.shared
    @State private var showingDataExport = false
    @State private var showingResetAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                // Health permissions section
                healthPermissionsSection
                
                // Background sync section
                backgroundSyncSection
                
                // Data management section
                dataManagementSection
                
                // Privacy and security section
                privacySection
                
                // App information section
                appInfoSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .alert("Reset All Data", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    Task {
                        await healthViewModel.resetAllData()
                    }
                }
            } message: {
                Text("This will permanently delete all your health data stored in this app. This action cannot be undone.")
            }
            .sheet(isPresented: $showingDataExport) {
                DataExportView()
            }
        }
    }
    
    // MARK: - Health Permissions Section
    private var healthPermissionsSection: some View {
        Section {
            // HealthKit authorization status
            HStack {
                Image(systemName: "heart.fill")
                    .foregroundColor(.red)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("HealthKit Access")
                        .font(.headline)
                    
                    Text(healthViewModel.isHealthKitAuthorized ? "Authorized" : "Not Authorized")
                        .font(.caption)
                        .foregroundColor(healthViewModel.isHealthKitAuthorized ? .green : .red)
                }
                
                Spacer()
                
                if healthViewModel.isHealthKitAuthorized {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                } else {
                    Button("Enable") {
                        healthViewModel.requestHealthKitPermissions()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
            .padding(.vertical, 4)
            
            // Individual permissions
            if healthViewModel.isHealthKitAuthorized {
                PermissionRow(
                    title: "Step Count",
                    icon: "figure.walk",
                    color: .blue,
                    status: .authorized
                )
                
                PermissionRow(
                    title: "Heart Rate",
                    icon: "heart.fill",
                    color: .red,
                    status: .authorized
                )
                
                PermissionRow(
                    title: "Active Energy",
                    icon: "flame.fill",
                    color: .orange,
                    status: .authorized
                )
                
                PermissionRow(
                    title: "Sleep Analysis",
                    icon: "moon.fill",
                    color: .purple,
                    status: .authorized
                )
            }
            
            // Open Health app settings
            Button(action: {
                if let url = URL(string: "x-apple-health://") {
                        UIApplication.shared.open(url)
                    }
            }) {
                HStack {
                    Image(systemName: "gear")
                        .foregroundColor(.gray)
                        .frame(width: 24)
                    
                    Text("Manage in Health App")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
        } header: {
            Text("Health Permissions")
        } footer: {
            Text("Grant access to health data types to enable automatic syncing and tracking.")
        }
    }
    
    // MARK: - Background Sync Section
    private var backgroundSyncSection: some View {
        Section {
            // Background sync toggle
            HStack {
                Image(systemName: "arrow.clockwise")
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Background Sync")
                        .font(.headline)
                    
                    Text("Automatically sync health data every 30 seconds")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Toggle("", isOn: Binding(
                    get: { backgroundSyncManager.backgroundSyncEnabled },
                    set: { newValue in
                        backgroundSyncManager.backgroundSyncEnabled = newValue
                        if newValue {
                            backgroundSyncManager.startBackgroundSync()
                        } else {
                            backgroundSyncManager.stopBackgroundSync()
                        }
                    }
                ))
            }
            .padding(.vertical, 4)
            
            // Last sync information
            if let lastSync = backgroundSyncManager.lastBackgroundSync {
                HStack {
                    Image(systemName: "clock")
                        .foregroundColor(.secondary)
                        .frame(width: 24)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Last Sync")
                            .font(.headline)
                        
                        Text(lastSync, style: .relative)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button("Sync Now") {
                        Task {
                            await backgroundSyncManager.forceSyncNow()
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(.vertical, 4)
            }
            
//            // Sync status
//            HStack {
//                Image(systemName: backgroundSyncManager.isRecentlysynced ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
//                    .foregroundColor(backgroundSyncManager.isRecentlysynced ? .green : .orange)
//                    .frame(width: 24)
//                
//                VStack(alignment: .leading, spacing: 2) {
//                    Text("Sync Status")
//                        .font(.headline)
//                    
//                    Text(backgroundSyncManager.syncStatus)
//                        .font(.caption)
//                        .foregroundColor(.secondary)
//                }
//                
//                Spacer()
//            }
//            .padding(.vertical, 4)
            
        } header: {
            Text("Sync Settings")
        } footer: {
            Text("Background sync keeps your health data up to date automatically. Disable to save battery life.")
        }
    }
    
    // MARK: - Data Management Section
    private var dataManagementSection: some View {
        Section {
            // Export data
            Button(action: {
                showingDataExport = true
            }) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.blue)
                        .frame(width: 24)
                    
                    Text("Export Health Data")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Reset all data
            Button(action: {
                showingResetAlert = true
            }) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .frame(width: 24)
                    
                    Text("Reset All Data")
                        .foregroundColor(.red)
                    
                    Spacer()
                }
            }
            
        } header: {
            Text("Data Management")
        } footer: {
            Text("Manage your stored health data and app storage.")
        }
    }
    
    // MARK: - Privacy Section
    private var privacySection: some View {
        Section {
            // Privacy policy
            Button(action: {
                if let url = URL(string: "https://your-privacy-policy-site.com") {
                    UIApplication.shared.open(url)
                }
            }) {
                HStack {
                    Image(systemName: "hand.raised.fill")
                        .foregroundColor(.blue)
                        .frame(width: 24)
                    
                    Text("Privacy Policy")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Data sharing
            HStack {
                Image(systemName: "person.2.fill")
                    .foregroundColor(.green)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Data Sharing")
                        .font(.headline)
                    
                    Text("Your data stays on your device")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "lock.fill")
                    .foregroundColor(.green)
            }
            .padding(.vertical, 4)
            
        } header: {
            Text("Privacy & Security")
        } footer: {
            Text("Your health data is encrypted and stored securely on your device. We never share your personal health information.")
        }
    }
    
    // MARK: - App Info Section
    private var appInfoSection: some View {
        Section {
            // App version
            HStack {
                Image(systemName: "info.circle")
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                Text("Version")
                
                Spacer()
                
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "N/A")
                    .foregroundColor(.secondary)
            }
            
            // Build number
            HStack {
                Image(systemName: "hammer")
                    .foregroundColor(.gray)
                    .frame(width: 24)
                
                Text("Build")
                
                Spacer()
                
                Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "N/A")
                    .foregroundColor(.secondary)
            }
            
            // Support
            Button(action: {
                if let url = URL(string: "https://your-support-site.com") {
                    UIApplication.shared.open(url)
                }
            }) {
                HStack {
                    Image(systemName: "questionmark.circle")
                        .foregroundColor(.green)
                        .frame(width: 24)
                    
                    Text("Support")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Rate app
            Button(action: {
                if let scene = UIApplication.shared.connectedScenes
                    .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                    AppStore.requestReview(in: scene)
                }
            }) {
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .frame(width: 24)
                    
                    Text("Rate This App")
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
        } header: {
            Text("About")
        }
    }
}

#Preview {
    PermissionsView()
        .environmentObject(HealthViewModel())
}
