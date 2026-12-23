//
//  DataExportView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct DataExportView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var exportFormat: ExportFormat = .json
    @State private var includeAchievements = true
    @State private var includeHealthData = true
    @State private var dateRange: DateRange = .all
    @State private var isExporting = false
    @State private var showShareSheet = false
    @State private var exportedFileURL: URL?
    @State private var showError = false
    @State private var errorMessage = ""
    
    private let realmManager = RealmManager.shared
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Export Format") {
                    Picker("Format", selection: $exportFormat) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                Section("Data to Include") {
                    Toggle("Health Data", isOn: $includeHealthData)
                    Toggle("Achievements", isOn: $includeAchievements)
                }
                
                Section("Date Range") {
                    Picker("Range", selection: $dateRange) {
                        ForEach(DateRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                }
                
                Section {
                    Button("Export Data") {
                        Task {
                            await exportData()
                        }
                    }
                    .disabled(!includeHealthData && !includeAchievements || isExporting)
                    
                    if isExporting {
                        HStack {
                            Spacer()
                            ProgressView()
                                .padding()
                            Text("Preparing export...")
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Export Data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isExporting)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = exportedFileURL {
                    ShareSheet(items: [url])
                }
            }
            .alert("Export Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    // MARK: - Export Functions
    
    private func exportData() async {
        await MainActor.run {
            isExporting = true
        }
        
        do {
            // Fetch data based on selections
            let data = await fetchDataToExport()
            
            // Create file URL
            let fileName = "HealthKitDemo_Export_\(Date().timeIntervalSince1970)\(exportFormat.fileExtension)"
            let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            
            // Export based on format
            switch exportFormat {
            case .json:
                try exportToJSON(data: data, fileURL: fileURL)
            case .csv:
                try exportToCSV(data: data, fileURL: fileURL)
            }
            
            await MainActor.run {
                exportedFileURL = fileURL
                isExporting = false
                showShareSheet = true
            }
            
            print("✅ Successfully exported data to \(fileName)")
            
        } catch {
            await MainActor.run {
                errorMessage = "Failed to export data: \(error.localizedDescription)"
                showError = true
                isExporting = false
            }
            print("❌ Export error: \(error)")
        }
    }
    
    private func fetchDataToExport() async -> [String: Any] {
        var exportData: [String: Any] = [:]
        
        // Add metadata
        exportData["exportDate"] = ISO8601DateFormatter().string(from: Date())
        exportData["exportFormat"] = exportFormat.rawValue
        exportData["dateRange"] = dateRange.rawValue
        
        // Fetch health data if included
        if includeHealthData {
            let healthData = await fetchHealthDataForRange()
            exportData["healthData"] = healthData
        }
        
        // Fetch achievements if included
        if includeAchievements {
            let achievements = await fetchAchievementsForRange()
            exportData["achievements"] = achievements
        }
        
        return exportData
    }
    
    private func fetchHealthDataForRange() async -> [[String: Any]] {
        let calendar = Calendar.current
        let endDate = Date()
        var startDate: Date
        
        switch dateRange {
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: endDate) ?? endDate
            print("📅 Exporting health data from last 7 days: \(startDate) to \(endDate)")
        case .month:
            startDate = calendar.date(byAdding: .day, value: -30, to: endDate) ?? endDate
            print("📅 Exporting health data from last 30 days: \(startDate) to \(endDate)")
        case .threeMonths:
            startDate = calendar.date(byAdding: .day, value: -90, to: endDate) ?? endDate
            print("📅 Exporting health data from last 90 days: \(startDate) to \(endDate)")
        case .all:
            startDate = calendar.date(byAdding: .year, value: -10, to: endDate) ?? endDate
            print("📅 Exporting all health data: \(startDate) to \(endDate)")
        }
        
        let data = await realmManager.getHealthDataForDateRange(from: startDate, to: endDate)
        print("📊 Found \(data.count) health data entries to export")
        return Array(data.map { $0.dictionaryRepresentation() })
    }
    
    private func fetchAchievementsForRange() async -> [[String: Any]] {
        let calendar = Calendar.current
        let endDate = Date()
        var startDate: Date
        
        switch dateRange {
        case .week:
            startDate = calendar.date(byAdding: .day, value: -7, to: endDate) ?? endDate
        case .month:
            startDate = calendar.date(byAdding: .day, value: -30, to: endDate) ?? endDate
        case .threeMonths:
            startDate = calendar.date(byAdding: .day, value: -90, to: endDate) ?? endDate
        case .all:
            startDate = calendar.date(byAdding: .year, value: -10, to: endDate) ?? endDate
        }
        
        let achievements = await realmManager.fetch(Achievement.self)
        let filtered = achievements.filter { $0.dateEarned >= startDate && $0.dateEarned <= endDate }
        print("🏆 Found \(filtered.count) achievements to export")
        return Array(filtered.map { $0.dictionaryRepresentation() })
    }
    
    private func exportToJSON(data: [String: Any], fileURL: URL) throws {
        let jsonData = try JSONSerialization.data(withJSONObject: data, options: .prettyPrinted)
        try jsonData.write(to: fileURL)
    }
    
    private func exportToCSV(data: [String: Any], fileURL: URL) throws {
        var csvString = ""
        
        // Export Health Data
        if let healthData = data["healthData"] as? [[String: Any]], !healthData.isEmpty {
            csvString += "Health Data\n"
            csvString += "Date,Steps,Heart Rate,Active Energy,Sleep Hours,Device Name,Synced From HealthKit\n"
            
            for entry in healthData {
                let dateStr = formatDate(entry["date"] as? TimeInterval ?? 0)
                let steps = entry["steps"] as? Int ?? 0
                let heartRate = entry["heartRate"] as? Double ?? 0.0
                let activeEnergy = entry["activeEnergy"] as? Double ?? 0.0
                let sleepHours = entry["sleepHours"] as? Double ?? 0.0
                let deviceName = entry["deviceName"] as? String ?? ""
                let synced = entry["syncedFromHealthKit"] as? Bool ?? false
                
                csvString += "\(dateStr),\(steps),\(heartRate),\(activeEnergy),\(sleepHours),\(deviceName),\(synced)\n"
            }
            csvString += "\n"
        }
        
        // Export Achievements
        if let achievements = data["achievements"] as? [[String: Any]], !achievements.isEmpty {
            csvString += "Achievements\n"
            csvString += "Title,Description,Date Earned,Category,Icon\n"
            
            for achievement in achievements {
                let title = achievement["title"] as? String ?? ""
                let description = achievement["description"] as? String ?? ""
                let dateEarned = formatDate(achievement["dateEarned"] as? TimeInterval ?? 0)
                let category = achievement["category"] as? String ?? ""
                let icon = achievement["iconName"] as? String ?? ""
                
                csvString += "\"\(title)\",\"\(description)\",\(dateEarned),\(category),\(icon)\n"
            }
        }
        
        try csvString.write(to: fileURL, atomically: true, encoding: .utf8)
    }
    
    private func formatDate(_ timestamp: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: timestamp)
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
    }
}

#Preview {
    DataExportView()
}
