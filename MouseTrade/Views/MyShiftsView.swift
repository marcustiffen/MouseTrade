import SwiftUI
import FirebaseFirestore



class MyShiftsViewModel: ObservableObject {
    @Published var shifts: [Shift] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let shiftManager = ShiftManager.shared
    
    func loadShifts(currentUserId: String) {
        Task {
            await loadMyShifts(currentUserId: currentUserId)
        }
    }
    
    @MainActor
    func loadMyShifts(currentUserId: String) async {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await shiftManager.getMyShifts(currentUserId: currentUserId)
            shifts = result.shifts
        } catch {
            errorMessage = "Failed to load shifts: \(error.localizedDescription)"
            print("Error loading my shifts: \(error)")
        }
        
        isLoading = false
    }
    
    func deleteShift(_ shift: Shift) async throws {
        try await shiftManager.deleteShift(id: shift.id)
    }
    
    func refreshData(currentUserId: String) {
        shifts = [] // Clear existing data
        loadShifts(currentUserId: currentUserId)
    }
}


struct MyShiftsView: View {
    @EnvironmentObject var profileModel: ProfileModel
    @StateObject var viewModel = MyShiftsViewModel()
    
    @State private var isEditMode: Bool = false
    @State private var selectedShift: Shift? = nil
    
    @State private var showMyTradedShifts = true
    @State private var showMySwappedShifts = true
    @State private var showMyShifts = true
    
    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.shifts.isEmpty {
                ProgressView("Loading shifts...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.shifts.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No shifts found")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    Text("Shifts you post or accept will appear here")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                List {
                    Section(
                        header: SectionHeaderView(
                            title: "Shifts I Traded For",
                            toggleState: $showMyTradedShifts
                        )
                    ) {
                        if showMyTradedShifts {
                            ForEach(viewModel.shifts.filter({
                                $0.acceptedBy?.userId == profileModel.user?.uid &&
                                $0.userId != profileModel.user?.uid
                            }), id: \.id) { shift in
                                ShiftRowView(shift: shift, showHubIdButton: showHubIdButton(shift), isEditMode: .constant(false))
                            }
                        }
                    }
                    
                    Section(
                        header: SectionHeaderView(
                            title: "Shifts I Traded Away",
                            toggleState: $showMySwappedShifts
                        )
                    ) {
                        if showMySwappedShifts {
                            ForEach(viewModel.shifts.filter({
                                $0.acceptedBy?.userId != profileModel.user?.uid &&
                                $0.userId == profileModel.user?.uid &&
                                $0.acceptedBy != nil
                            }), id: \.id) { shift in
                                ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
                                    .onTapGesture {
                                        if isEditMode == true {
                                            selectedShift = shift
                                        }
                                    }
                            }
                        }
                    }
                    
                    Section(
                        header: SectionHeaderView(
                            title: "My Untraded Shifts",
                            toggleState: $showMyShifts
                        )
                    ) {
                        if showMyShifts {
                            ForEach(viewModel.shifts.filter({
                                $0.acceptedBy == nil &&
                                $0.userId == profileModel.user?.uid
                            }), id: \.id) { shift in
                                ShiftRowView(shift: shift, showHubIdButton: showHubIdButton(shift), isEditMode: $isEditMode)
                                    .onTapGesture {
                                        if isEditMode == true {
                                            selectedShift = shift
                                        }
                                    }
                            }
                        }
                    }
                }
                .refreshable {
                    guard let currentUser = profileModel.user else { return }
                    viewModel.refreshData(currentUserId: currentUser.uid)
                }
            }
        }
        .navigationTitle("My Shifts")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isEditMode.toggle()
                } label: {
                    Text(isEditMode == false ? "Edit" : "Done")
                }
            }
        }
        .sheet(item: $selectedShift) { shift in
            NavigationStack {
                EditTradeView(viewModel: viewModel, editingShift: shift)
                    .environmentObject(profileModel)
            }
        }
        .onAppear {
            guard let currentUser = profileModel.user else { return }
            if viewModel.shifts.isEmpty {
                viewModel.loadShifts(currentUserId: currentUser.uid)
            }
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
            }
        }
    }
    
    func showHubIdButton(_ shift: Shift) -> Bool {
        return shift.userWhoAcceptedTrade == profileModel.user?.uid
    }
}



//struct EditTradeView: View {
//    @ObservedObject var viewModel: MyShiftsViewModel
//    @EnvironmentObject var profileModel: ProfileModel
//    @EnvironmentObject var landManager: LandManager
//    @Environment(\.dismiss) private var dismiss
//    
//    let editingShift: Shift
//    
//    // Editable properties
//    @State private var selectedLand: Land?
//    @State private var selectedLocation: String?
//    @State private var selectedDate: Date
//    @State private var duration: Double
//    
//    // UI state
//    @State private var isUpdating = false
//    @State private var showingAlert = false
//    @State private var alertMessage = ""
//    
//    // Computed property for available locations
//    var availableLocations: [String] {
//        selectedLand?.locations ?? []
//    }
//    
//    init(viewModel: MyShiftsViewModel, editingShift: Shift) {
//        self.viewModel = viewModel
//        self.editingShift = editingShift
//        
//        // Initialize state with current shift values
//        _selectedLand = State(initialValue: nil) // Will be set in onAppear
//        _selectedLocation = State(initialValue: nil)
//        _selectedDate = State(initialValue: editingShift.date)
//        _duration = State(initialValue: editingShift.duration)
//    }
//    
//    var body: some View {
//        Form {
//            Section(header: Text("Shift Details")) {
//                // Land Picker
//                Picker("Land", selection: $selectedLand) {
//                    Text("Choose a land").tag(nil as Land?)
//                    
//                    ForEach(landManager.lands, id: \.id) { land in
//                        Text(land.id.replacingOccurrences(of: "_", with: " "))
//                            .tag(Optional(land))
//                    }
//                    
//                    .onAppear {
//                        // Set the initial land based on the shift's land ID
//                        selectedLand = landManager.lands.first { $0.id == editingShift.land }
//                    }
//                }
//                .pickerStyle(.menu)
//                .onChange(of: selectedLand) {
//                    // Reset location when land changes
//                    selectedLocation = nil
//                }
//                
//                // Location Picker
//                if let _ = selectedLand, !availableLocations.isEmpty {
//                    Picker("Location", selection: $selectedLocation) {
//                        Text("Choose a location").tag(nil as String?)
//                        
//                        ForEach(availableLocations, id: \.self) { location in
//                            Text(location).tag(Optional(location))
//                        }
//                        .onAppear {
//                            selectedLocation = editingShift.location
//                        }
//                    }
//                    .pickerStyle(.menu)
//                }
//                
//                // Date Picker
//                DatePicker("Date",
//                           selection: $selectedDate,
//                           displayedComponents: [.date, .hourAndMinute])
//                
//                // Duration Stepper
//                HStack {
//                    Text("Duration")
//                    Spacer()
//                    Stepper(value: $duration, in: 0.5...12, step: 0.5) {
//                        Text("\(duration, specifier: "%.1f") hours")
//                    }
//                }
//            }
//            
//            Section(header: Text("Current Status")) {
//                HStack {
//                    Text("Status")
//                    Spacer()
//                    Text(editingShift.status.capitalized)
//                        .foregroundColor(statusColor(for: editingShift.status))
//                        .fontWeight(.medium)
//                }
//                
//                if let acceptedBy = editingShift.acceptedBy {
//                    HStack {
//                        Text("Accepted By")
//                        Spacer()
//                        VStack(alignment: .trailing) {
//                            Text(acceptedBy.userName)
//                                .fontWeight(.medium)
//                            Text("Hub: \(acceptedBy.hubId)")
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                        }
//                    }
//                }
//            }
//            
//            Section {
//                Button(action: confirmChanges) {
//                    HStack {
//                        if isUpdating {
//                            ProgressView()
//                                .scaleEffect(0.8)
//                                .padding(.trailing, 4)
//                        }
//                        Text("Confirm Changes")
//                            .fontWeight(.medium)
//                    }
//                    .frame(maxWidth: .infinity)
//                    .foregroundColor(.white)
//                }
//                .listRowBackground(Color.blue)
//                .disabled(isUpdating || !hasChanges())
//            }
//            
//            Section {
//                Button {
//                    Task {
//                        try await viewModel.deleteShift(editingShift)
//                        alertMessage = "Shift deleted successfully."
//                        showingAlert = true
////                        await viewModel.loadMyShifts(currentUserId: profileModel.user?.uid ?? "")
//                    }
//                } label: {
//                    HStack {
//                        Spacer()
//                        Text("Delete Shift")
//                            .fontWeight(.regular)
//                            .foregroundColor(.red)
//                        Spacer()
//                    }
//                }
//                .listRowBackground(Color.clear)
//            }
//        }
//        .navigationTitle("Edit Shift")
//        .navigationBarTitleDisplayMode(.inline)
//        .toolbar {
//            ToolbarItem(placement: .navigationBarLeading) {
//                Button("Cancel") {
//                    dismiss()
//                }
//                .disabled(isUpdating)
//            }
//        }
//        .alert("Update Result", isPresented: $showingAlert) {
//            Button("OK") {
//                if alertMessage.contains("successfully") {
//                    dismiss()
//                }
//            }
//        } message: {
//            Text(alertMessage)
//        }
//        
//    }
//    
//    private func hasChanges() -> Bool {
//        return selectedLand?.id != editingShift.land ||
//        selectedLocation != editingShift.location ||
//        selectedDate != editingShift.date ||
//        duration != editingShift.duration
//    }
//    
//    private func statusColor(for status: String) -> Color {
//        switch status.lowercased() {
//        case "available", "waiting":
//            return .green
//        case "unavailable", "swapped", "Traded For":
//            return .blue
//        case "expired":
//            return .red
//        default:
//            return .gray
//        }
//    }
//    
//    private func confirmChanges() {
//        guard hasChanges() else { return }
//        
//        Task {
//            await updateShift()
//        }
//    }
//    
//    @MainActor
//    private func updateShift() async {
//        isUpdating = true
//        
//        do {
//            // Validate required fields
//            guard let selectedLand = selectedLand,
//                  let selectedLocation = selectedLocation else {
//                alertMessage = "Please select both land and location"
//                showingAlert = true
//                isUpdating = false
//                return
//            }
//            
//            // Create updated shift object
//            var updatedShift = editingShift
//            updatedShift.land = selectedLand.id
//            updatedShift.location = selectedLocation
//            updatedShift.date = selectedDate
//            updatedShift.duration = duration
//            
//            // Update in Firestore
//            try await ShiftManager.shared.updateShift(updatedShift)
//            
//            // Refresh the local data
////            if let currentUser = profileModel.user {
////                viewModel.refreshData(currentUserId: currentUser.uid)
////            }
//            
//            alertMessage = "Shift updated successfully!"
//            showingAlert = true
//            
//        } catch {
//            alertMessage = "Failed to update shift: \(error.localizedDescription)"
//            showingAlert = true
//        }
//        
//        isUpdating = false
//    }
//}



struct EditTradeView: View {
    @ObservedObject var viewModel: MyShiftsViewModel
    @EnvironmentObject var profileModel: ProfileModel
    @EnvironmentObject var landManager: LandManager
    @Environment(\.dismiss) private var dismiss
    
    var editingShift: Shift
    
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
    
    init(viewModel: MyShiftsViewModel, editingShift: Shift) {
        self.viewModel = viewModel
        self.editingShift = editingShift
        
        // Initialize state with current shift values
        _selectedDate = State(initialValue: editingShift.date)
        _duration = State(initialValue: editingShift.duration)
        _selectedLand = State(initialValue: nil) // Will be set in onAppear
        _selectedLocation = State(initialValue: nil) // Will be set in onAppear
    }
    
    var body: some View {
        Form {
            Section(header: Text("Shift Details")) {
                // Land Selection
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Select your Land", selection: $selectedLand) {
                        Text("Choose a land").tag(nil as Land?)
                        
                        ForEach(landManager.lands, id: \.id) { land in
                            Text(land.id.replacingOccurrences(of: "_", with: " "))
                                .tag(Optional(land))
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: selectedLand) {
                        // Reset location when land changes
                        selectedLocation = nil
                    }
                }
                
                // Location Selection
                if let _ = selectedLand, !availableLocations.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Select Location", selection: $selectedLocation) {
                            Text("Choose a location").tag(nil as String?)
                            
                            ForEach(availableLocations, id: \.self) { location in
                                Text(location).tag(Optional(location))
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }
                
                // Date Selection
                VStack(alignment: .leading, spacing: 8) {
                    DatePicker("Select Date",
                              selection: $selectedDate,
                              displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                }
                
                // Duration Selection
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Shift Duration:")
                            .font(.headline)
                        
                        Text("\(duration, specifier: "%.1f") hours")
                    }
                    
                    Slider(value: $duration, in: 0.5...12.0, step: 0.5)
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
                        Text("Update Shift")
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
                        do {
                            try await viewModel.deleteShift(editingShift)
                            
                            guard let currentUser = profileModel.user else { return }
                            viewModel.refreshData(currentUserId: currentUser.uid)
                            
                            alertMessage = "Shift deleted successfully."
                            showingAlert = true
                        } catch {
                            alertMessage = "Failed to delete shift: \(error.localizedDescription)"
                            showingAlert = true
                        }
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
        .onAppear {
            // Initialize the selected land based on the editing shift
            selectedLand = landManager.lands.first { $0.id == editingShift.land }
            
            // Initialize the selected location if it exists in the land's locations
            if let currentLand = selectedLand,
               let locations = currentLand.locations,
               locations.contains(editingShift.location) {
                selectedLocation = editingShift.location
            }
        }
        .alert("Result", isPresented: $showingAlert) {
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
        case "unavailable", "swapped", "traded for":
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
            
            alertMessage = "Shift updated successfully!"
            showingAlert = true
            
            guard let currentUser = profileModel.user else { return }
            viewModel.refreshData(currentUserId: currentUser.uid)
            
        } catch {
            alertMessage = "Failed to update shift: \(error.localizedDescription)"
            showingAlert = true
        }
        
        isUpdating = false
    }
}



struct SectionHeaderView: View {
    let title: String
    @Binding var toggleState: Bool
    
    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Button(action: {
                withAnimation {
                    toggleState.toggle()
                }
            }) {
                Text(toggleState ? "Hide" : "Show")
                    .font(.caption)
                    .foregroundColor(.accentColor)
            }
        }
    }
}




#Preview {
    let dummyShift = Shift(id: "", userId: "", userName: "", hubId: "", land: "", location: "", date: Date(), duration: 4.0, status: "available", createdAt: Date(), userWhoAcceptedTrade: "", acceptedBy: nil)
    
    let viewModel = MyShiftsViewModel()
    let landManager = LandManager()
    let profileModel = ProfileModel()

    
    NavigationView {
        EditTradeView(viewModel: viewModel, editingShift: dummyShift)
            .environmentObject(profileModel)
            .environmentObject(landManager)
    }
}
