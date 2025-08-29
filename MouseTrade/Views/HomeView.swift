import SwiftUI
import FirebaseFirestore
import Combine


@MainActor
class HomeViewModel: ObservableObject {
    @Published var shifts: [Shift] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    
    private let shiftManager = ShiftManager.shared
    
    private var cancellables = Set<AnyCancellable>()
    
    
    func addListenerForMyShifts(for currentUserId: String) {
        shiftManager.getMyShiftsListener(currentUserId: currentUserId)
            .sink { completion in
                // Handle error if needed
            } receiveValue: { [weak self] shifts in
                self?.shifts = shifts
            }
            .store(in: &cancellables)
    }
    
    
    func deleteShift(_ shift: Shift) async throws {
        try await shiftManager.deleteShift(id: shift.id)
    }
    
}



struct HomeView: View {
    
    @StateObject private var viewModel = HomeViewModel()
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var showMyShifts = true
    @State private var isEditMode: Bool = false
    @State private var showCreateShiftSheet: Bool = false
    @State private var selectedShift: Shift? = nil

    
    var body: some View {
        VStack {
            List {
//                Button("Create Shift") {
//                    showCreateShiftSheet.toggle()
//                }
                
                Section(
                    header: SectionHeaderView(
                        title: "My Shifts",
                        toggleState: $showMyShifts
                    )
                ) {
                    if showMyShifts {
                        ForEach(viewModel.shifts.filter({
                            $0.acceptedBy?.userId == profileModel.user?.uid ||
                            $0.userId == profileModel.user?.uid
                        }), id: \.id) { shift in
                            ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: $isEditMode)
                                .listRowBackground(Color.white.opacity(0.1))
//                                .onTapGesture {
//                                    if isEditMode == true {
//                                        selectedShift = shift
//                                    }
//                                }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden) // hide default List background
            .background(Color.mouseTradeBlue) // your custom background
            .listStyle(.insetGrouped)
        }
        .onAppear {
            viewModel.addListenerForMyShifts(for: profileModel.user?.uid ?? "")
        }
        .backgroundColour()
        .navigationTitle("Home")
        .sheet(item: $selectedShift) { shift in
            NavigationStack {
                EditTradeView(viewModel: viewModel, editingShift: shift)
                    .environmentObject(profileModel)
            }
        }
//        .toolbar {
//            ToolbarItem(placement: .topBarTrailing) {
//                Button {
//                    isEditMode.toggle()
//                } label: {
//                    Text(isEditMode == false ? "Edit" : "Done")
//                }
//            }
//        }
    }
    
    func showHubIdButton(_ shift: Shift) -> Bool {
        return shift.userWhoAcceptedTrade == profileModel.user?.uid
    }
}




struct EditTradeView: View {
    @ObservedObject var viewModel: HomeViewModel
    @EnvironmentObject var profileModel: ProfileModel
    @EnvironmentObject var landManager: LandManager
    @Environment(\.dismiss) private var dismiss
    
    let editingShift: Shift
    
    // Editable properties
    @State private var selectedLand: Land?
    @State private var selectedLocation: String?
    @State private var selectedDate: Date
    @State private var duration: Double
    
    // UI state
    @State private var isUpdating = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    
    // Computed property for available locations
    var availableLocations: [String] {
        selectedLand?.locations ?? []
    }
    
    init(viewModel: HomeViewModel, editingShift: Shift) {
        self.viewModel = viewModel
        self.editingShift = editingShift
        
        // Initialize state with current shift values
        _selectedLand = State(initialValue: nil) // Will be set in onAppear
        _selectedLocation = State(initialValue: nil)
        _selectedDate = State(initialValue: editingShift.date)
        _duration = State(initialValue: editingShift.duration)
    }
    
    var body: some View {
        Form {
            Section(header: Text("Shift Details")) {
                // Land Picker
                Picker("Land", selection: $selectedLand) {
                    Text("Choose a land").tag(nil as Land?)
                    
                    ForEach(landManager.lands, id: \.id) { land in
                        Text(land.id.replacingOccurrences(of: "_", with: " "))
                            .tag(Optional(land))
                    }
                    .onAppear {
                        // Set the initial land based on the shift's land ID
                        selectedLand = landManager.lands.first { $0.id == editingShift.land }
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: selectedLand) {
                    // Reset location when land changes
                    selectedLocation = nil
                }
                
                // Location Picker
                if let _ = selectedLand, !availableLocations.isEmpty {
                    Picker("Location", selection: $selectedLocation) {
                        Text("Choose a location").tag(nil as String?)
                        
                        ForEach(availableLocations, id: \.self) { location in
                            Text(location).tag(Optional(location))
                        }
                        .onAppear {
                            selectedLocation = editingShift.location
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                // Date Picker
                DatePicker("Date",
                           selection: $selectedDate,
                           displayedComponents: [.date, .hourAndMinute])
                
                // Duration Stepper
                HStack {
                    Text("Duration")
                    Spacer()
                    Stepper(value: $duration, in: 0.5...12, step: 0.5) {
                        Text("\(duration, specifier: "%.1f") hours")
                    }
                }
            }
            
            Section(header: Text("Current Status")) {
                HStack {
                    Text("Status")
                    Spacer()
                    Text(editingShift.status.capitalized)
                        .foregroundColor(statusColor(for: editingShift.status))
                        .fontWeight(.medium)
                }
                
                if let acceptedBy = editingShift.acceptedBy {
                    HStack {
                        Text("Accepted By")
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(acceptedBy.userName)
                                .fontWeight(.medium)
                            Text("Hub: \(acceptedBy.hubId)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            Section {
                Button(action: confirmChanges) {
                    HStack {
                        if isUpdating {
                            ProgressView()
                                .scaleEffect(0.8)
                                .padding(.trailing, 4)
                        }
                        Text("Confirm Changes")
                            .fontWeight(.medium)
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.white)
                }
                .listRowBackground(Color.blue)
                .disabled(isUpdating || !hasChanges())
            }
            
            Section {
                Button {
                    Task {
                        try await viewModel.deleteShift(editingShift)
                        alertMessage = "Shift deleted successfully."
                        showingAlert = true
//                        await viewModel.loadMyShifts(currentUserId: profileModel.user?.uid ?? "")
                    }
                } label: {
                    HStack {
                        Spacer()
                        Text("Delete Shift")
                            .fontWeight(.regular)
                            .foregroundColor(.red)
                        Spacer()
                    }
                }
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Edit Shift")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
                .disabled(isUpdating)
            }
        }
        .alert("Update Result", isPresented: $showingAlert) {
            Button("OK") {
                if alertMessage.contains("successfully") {
                    dismiss()
                }
            }
        } message: {
            Text(alertMessage)
        }
        
    }
    
    private func hasChanges() -> Bool {
        return selectedLand?.id != editingShift.land ||
        selectedLocation != editingShift.location ||
        selectedDate != editingShift.date ||
        duration != editingShift.duration
    }
    
    private func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "available", "waiting":
            return .green
        case "unavailable", "swapped", "Traded For":
            return .blue
        case "expired":
            return .red
        default:
            return .gray
        }
    }
    
    private func confirmChanges() {
        guard hasChanges() else { return }
        
        Task {
            await updateShift()
        }
    }
    
    @MainActor
    private func updateShift() async {
        isUpdating = true
        
        do {
            // Validate required fields
            guard let selectedLand = selectedLand,
                  let selectedLocation = selectedLocation else {
                alertMessage = "Please select both land and location"
                showingAlert = true
                isUpdating = false
                return
            }
            
            // Create updated shift object
            var updatedShift = editingShift
            updatedShift.land = selectedLand.id
            updatedShift.location = selectedLocation
            updatedShift.date = selectedDate
            updatedShift.duration = duration
            
            // Update in Firestore
            try await ShiftManager.shared.updateShift(updatedShift)
            
            // Refresh the local data
//            if let currentUser = profileModel.user {
//                viewModel.refreshData(currentUserId: currentUser.uid)
//            }
            
            alertMessage = "Shift updated successfully!"
            showingAlert = true
            
        } catch {
            alertMessage = "Failed to update shift: \(error.localizedDescription)"
            showingAlert = true
        }
        
        isUpdating = false
    }
}
