import SwiftUI
import Foundation


@MainActor
class CreateTradeViewModel: ObservableObject {
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isCreatingShift = false
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = "Shift Creation"
    
    // Form state
    @Published var selectedLand: Land? = nil
    @Published var selectedLocation: String? = nil
    @Published var selectedDate = Date()
    @Published var duration: Double = 0.0
    
    private let shiftManager = ShiftManager.shared
    
    var availableLocations: [String] {
        selectedLand?.locations ?? []
    }
    
    var isFormValid: Bool {
        selectedLand != nil &&
        selectedLocation != nil &&
        !selectedLocation!.isEmpty &&
        duration > 0.0 &&
        selectedDate > Date()
    }
    
    func onLandChanged() {
        // Reset location when land changes
        selectedLocation = nil
    }
    
    func createShift(userId: String, userName: String, hubId: String) async {
        guard let selectedLand = selectedLand,
              let selectedLocation = selectedLocation else {
            showError("Please select both land and location")
            return
        }
        
        guard selectedDate > Date() else {
            showError("Please select a future date")
            return
        }
        
        isCreatingShift = true
        
        do {
            let newShift = Shift(userId: userId, userName: userName, hubId: hubId, land: selectedLand.id, location: selectedLocation, date: selectedDate, duration: duration, status: "available", acceptedBy: nil)
            
            try await shiftManager.createNewShift(shift: newShift)
            
            showSuccess("Shift created successfully!")
            
        } catch {
            showError("Error creating shift: \(error.localizedDescription)")
        }
        
        isCreatingShift = false
    }
    
    
    private func showError(_ message: String) {
        alertTitle = "Error"
        alertMessage = message
        showAlert = true
    }
    
    private func showSuccess(_ message: String) {
        alertTitle = "Success"
        alertMessage = message
        showAlert = true
    }
    
    func resetForm() {
        selectedLand = nil
        selectedLocation = nil
        selectedDate = Date()
        errorMessage = nil
        alertMessage = ""
        showAlert = false
    }
}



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
                            
                            // Date Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Shift Date")
                                    .font(.headline)
                                
                                DatePicker("Select Start Date", selection: $viewModel.selectedDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                                    .datePickerStyle(.compact)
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
//        guard viewModel.validateUserInfo(user: profileModel.user) else { return }
        
        guard let user = profileModel.user else { return }
        
        Task {
            await viewModel.createShift(
                userId: user.uid,
                userName: user.name ?? "Unknown",
                hubId: user.hubId ?? ""
            )
        }
    }
}
