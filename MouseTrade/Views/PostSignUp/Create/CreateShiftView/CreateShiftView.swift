//import SwiftUI
//import Foundation
//
//
//
//struct CreateShiftView: View {
//    @Binding var showCreateTradeSheet: Bool
//    
//    @EnvironmentObject var profileModel: ProfileModel
//    @EnvironmentObject var landManager: LandManager
//    @StateObject var viewModel = CreateTradeViewModel()
//    
//    var body: some View {
//            VStack(spacing: 20) {
//                if viewModel.isLoading {
//                    ProgressView("Loading lands...")
//                        .frame(maxWidth: .infinity, maxHeight: .infinity)
//                } else {
//                    ScrollView {
//                        VStack(alignment: .leading, spacing: 20) {
//                            
//                            // Land Selection
//                            VStack(alignment: .leading, spacing: 8) {
//                                Text("Select Land")
//                                    .font(.headline)
//                                
//                                Picker("Select your Land", selection: $viewModel.selectedLand) {
//                                    Text("Choose a land").tag(nil as Land?)
//                                    
//                                    ForEach(landManager.lands, id: \.id) { land in
//                                        Text(land.id.replacingOccurrences(of: "_", with: " "))
//                                            .tag(Optional(land))
//                                    }
//                                }
//                                .pickerStyle(.menu)
//                                .onChange(of: viewModel.selectedLand) {
//                                    viewModel.onLandChanged()
//                                }
//                            }
//                            
//                            // Location Selection
//                            if let _ = viewModel.selectedLand, !viewModel.availableLocations.isEmpty {
//                                VStack(alignment: .leading, spacing: 8) {
//                                    Text("Select Location")
//                                        .font(.headline)
//                                    
//                                    Picker("Select Location", selection: $viewModel.selectedLocation) {
//                                        Text("Choose a location").tag(nil as String?)
//                                        
//                                        ForEach(viewModel.availableLocations, id: \.self) { location in
//                                            Text(location).tag(Optional(location))
//                                        }
//                                    }
//                                    .pickerStyle(.menu)
//                                }
//                            }
//                            
//                            // Date Selection
//                            VStack(alignment: .leading, spacing: 8) {
//                                Text("Shift Date")
//                                    .font(.headline)
//                                
//                                DatePicker("Select Start Date", selection: $viewModel.selectedDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
//                                    .datePickerStyle(.compact)
//                            }
//                            
//                            // Duration slider
//                            VStack(alignment: .leading, spacing: 8) {
//                                HStack {
//                                    Text("Shift Duration:")
//                                        .font(.headline)
//                                    
//                                    Text("\(viewModel.duration, specifier: "%.1f") hours")
//                                }
//                                
//                                Slider(value: $viewModel.duration, in: 0.0...14.0, step: 0.5)
//                            }
//                            
//                            Spacer()
//                        }
//                        .padding()
//                    }
//                    
//                    // Create Button
//                    Button(action: createShift) {
//                        if viewModel.isCreatingShift {
//                            HStack {
//                                ProgressView()
//                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
//                                    .scaleEffect(0.8)
//                                Text("Creating...")
//                            }
//                        } else {
//                            Text("Create Shift")
//                        }
//                    }
//                    .frame(maxWidth: .infinity)
//                    .frame(height: 50)
//                    .background(viewModel.isFormValid ? Color.blue : Color.gray)
//                    .foregroundColor(.white)
//                    .cornerRadius(10)
//                    .disabled(!viewModel.isFormValid || viewModel.isCreatingShift)
//                    .padding(.horizontal)
//                    .padding(.bottom)
//                }
//            }
//            .navigationTitle("Create Shift")
//            .navigationBarTitleDisplayMode(.inline)
//            .navigationBarItems(
//                leading: Button("Cancel") {
//                    showCreateTradeSheet = false
//                }
//            )
//            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
//                Button("OK") {
//                    if viewModel.alertTitle == "Success" {
//                        showCreateTradeSheet = false
//                    }
//                }
//            } message: {
//                Text(viewModel.alertMessage)
//            }
//            .onDisappear {
//                viewModel.resetForm()
//            }
//        
//    }
//    
//    private func createShift() {
////        guard viewModel.validateUserInfo(user: profileModel.user) else { return }
//        
//        guard let user = profileModel.user else { return }
//        
//        Task {
//            await viewModel.createShift(
//                userId: user.uid,
//                userName: user.name ?? "Unknown",
//                hubId: user.hubId ?? ""
//            )
//        }
//    }
//}


import SwiftUI
import Foundation



struct CreateShiftView: View {
    @Binding var showCreateTradeSheet: Bool
    
    @EnvironmentObject var profileModel: ProfileModel
    @EnvironmentObject var landManager: LandManager
    @StateObject var viewModel = CreateTradeViewModel()
    
    var body: some View {
            VStack(spacing: 20) {
                if viewModel.isLoading {
                    ProgressView("Loading lands...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            
                            // Land Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Select Land")
                                    .font(.headline)
                                
                                Picker("Select your Land", selection: $viewModel.selectedLand) {
                                    Text("Choose a land").tag(nil as Land?)
                                    
                                    ForEach(landManager.lands, id: \.id) { land in
                                        Text(land.id.replacingOccurrences(of: "_", with: " "))
                                            .tag(Optional(land))
                                    }
                                }
                                .pickerStyle(.menu)
                                .onChange(of: viewModel.selectedLand) {
                                    viewModel.onLandChanged()
                                }
                            }
                            
                            // Location Selection
                            if let _ = viewModel.selectedLand, !viewModel.availableLocations.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Select Location")
                                        .font(.headline)
                                    
                                    Picker("Select Location", selection: $viewModel.selectedLocation) {
                                        Text("Choose a location").tag(nil as String?)
                                        
                                        ForEach(viewModel.availableLocations, id: \.self) { location in
                                            Text(location).tag(Optional(location))
                                        }
                                    }
                                    .pickerStyle(.menu)
                                }
                            }
                            
                            // Timezone Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Time Zone")
                                    .font(.headline)
                                
                                Picker("Select Time Zone", selection: $viewModel.selectedTimeZone) {
                                    ForEach(viewModel.timeZones, id: \.identifier) { timeZone in
                                        Text(timeZone.identifier)
                                            .tag(timeZone)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            
                            // Date Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Shift Date & Time")
                                    .font(.headline)
                                
                                DatePicker("Select Start Date", selection: $viewModel.selectedDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                    .datePickerStyle(.compact)
                                    .environment(\.timeZone, viewModel.selectedTimeZone)
                                
                                // Show the converted time
                                if viewModel.selectedTimeZone != TimeZone.current {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Local Time Preview:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        
                                        Text(formatDateInTimeZone(viewModel.adjustedDateForTimeZone, timeZone: TimeZone.current))
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.top, 4)
                                }
                            }
                            
                            // Duration slider
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Shift Duration:")
                                        .font(.headline)
                                    
                                    Text("\(viewModel.duration, specifier: "%.1f") hours")
                                }
                                
                                Slider(value: $viewModel.duration, in: 0.0...14.0, step: 0.5)
                            }
                            
                            Spacer()
                        }
                        .padding()
                    }
                    
                    // Create Button
                    Button(action: createShift) {
                        if viewModel.isCreatingShift {
                            HStack {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                                Text("Creating...")
                            }
                        } else {
                            Text("Create Shift")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(viewModel.isFormValid ? Color.blue : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .disabled(!viewModel.isFormValid || viewModel.isCreatingShift)
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .navigationTitle("Create Shift")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") {
                    showCreateTradeSheet = false
                }
            )
            .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
                Button("OK") {
                    if viewModel.alertTitle == "Success" {
                        showCreateTradeSheet = false
                    }
                }
            } message: {
                Text(viewModel.alertMessage)
            }
            .onDisappear {
                viewModel.resetForm()
            }
        
    }
    
    private func createShift() {
        guard let user = profileModel.user else { return }
        
        Task {
            await viewModel.createShift(
                userId: user.uid,
                userName: user.name ?? "Unknown",
                hubId: user.hubId ?? ""
            )
        }
    }
    
    private func formatDateInTimeZone(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
