//
//  ManualStepEntryView.swift
//  HealthKitDemo
//
//  Created by DREAMWORLD on 31/07/25.
//

import SwiftUI

struct ManualStepEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var healthViewModel: HealthViewModel
    @State private var stepCount = ""
    @State private var selectedDate = Date()
    @State private var notes = ""
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Step Count") {
                    TextField("Enter steps", text: $stepCount)
                        .keyboardType(.numberPad)
                        .disabled(isSaving)
                }
                
//                Section("Date") {
//                    DatePicker("Date", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
//                }
                
                Section("Notes (Optional)") {
                    TextField("Add notes about this activity", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .disabled(isSaving)
                }
                
                if !healthViewModel.isHealthKitAuthorized {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("HealthKit write permission required to sync to Health app")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section {
                    Button("Add Steps") {
                        if let steps = Int(stepCount), steps > 0 {
                            Task {
                                isSaving = true
                                await healthViewModel.addManualSteps(steps)
                                isSaving = false
                                
                                // Check if there was an error
                                if let error = healthViewModel.errorMessage {
                                    errorMessage = error
                                    showError = true
                                } else {
                                    dismiss()
                                }
                            }
                        }
                    }
                    .disabled(stepCount.isEmpty || Int(stepCount) == nil || isSaving)
                    
                    if isSaving {
                        HStack {
                            Spacer()
                            ProgressView()
                                .padding()
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Add Manual Steps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") {
                    healthViewModel.errorMessage = nil
                }
            } message: {
                Text(errorMessage)
            }
        }
    }
}
