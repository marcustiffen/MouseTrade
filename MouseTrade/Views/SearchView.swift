import SwiftUI
import FirebaseFirestore



@MainActor
class SearchViewModel: ObservableObject {
    @Published var shifts: [Shift] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Filter properties
    @Published var selectedLand: Land? = nil
    @Published var selectedLocation: String? = "All" // Changed to nil instead of "All"
    @Published var sortByDateDescending: Bool = true
    @Published var searchText: String = ""
    
    // Dynamic filter options
    var availableLocations: [String] {
        guard let selectedLand = selectedLand else { return [] }
        return ["All"] + (selectedLand.locations ?? []) // Add "All" option plus land-specific locations
    }
    
    var lastDocument: DocumentSnapshot?
    private let shiftManager = ShiftManager.shared
    private let landManager = LandManager.shared
    
    init() {
        Task {
            await loadShifts()
        }
    }
    
    func loadShifts() async {
        Task {
            await searchShifts(loadMore: false)
        }
    }
    
    func loadMoreShifts() {
        Task {
            await searchShifts(loadMore: true)
        }
    }
    
    @MainActor
    private func searchShifts(loadMore: Bool) async {
        guard !isLoading else { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let land = selectedLand
            let location = selectedLocation == "All" || selectedLocation == nil ? nil : selectedLocation
//            let status = selectedStatus == "All" || selectedStatus.isEmpty ? nil : selectedStatus
            
            let result = try await shiftManager.getAllShifts(dateDescending: sortByDateDescending, forLand: land?.id, location: location, status: "available", count: 5, lastDocument: loadMore ? lastDocument : nil)
            
            if loadMore {
                shifts.append(contentsOf: result.shifts)
            } else {
                shifts = result.shifts
                print("Search model shifts count: \(shifts.count)")
            }
            
            lastDocument = result.lastDocument
            
        } catch {
            errorMessage = "Failed to load shifts: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func applyFilters() async {
        lastDocument = nil
        await loadShifts()
    }
    
    func refreshData() {
        Task {
            await searchShifts(loadMore: false)
        }
    }
    
    func clearFilters() async {
        selectedLand = nil
        selectedLocation = nil
//        selectedStatus = "All"
        searchText = ""
        sortByDateDescending = true
        await applyFilters()
    }
}



//struct SearchView: View {
//    @EnvironmentObject var profileModel: ProfileModel
//    @StateObject var searchViewModel = SearchViewModel()
//    @State private var showFilters = false
//    @State private var showShiftTradeView = false
//    
//    @State private var selectedShift: Shift? = nil
//    
//    var filteredShifts: [Shift] {
//        if searchViewModel.searchText.isEmpty {
//            return searchViewModel.shifts
//        } else {
//            return searchViewModel.shifts.filter { shift in
//                shift.land.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
//                shift.location.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
//                shift.userName.localizedCaseInsensitiveContains(searchViewModel.searchText)
//            }
//        }
//    }
//    
//    var body: some View {
//        VStack(spacing: 0) {
//            HStack {
//                Spacer()
//                
//                if hasActiveFilters {
//                    Button("Clear All") {
//                        Task {
//                            await searchViewModel.clearFilters()
//                        }
//                    }
//                    .foregroundColor(.red)
//                    .font(.caption)
//                }
//            }
//            .padding(.horizontal)
//            .padding(.vertical, 8)
//            
//            // Active Filter Tags
//            if hasActiveFilters {
//                ScrollView(.horizontal, showsIndicators: false) {
//                    HStack {
//                        ForEach(activeFilterTags, id: \.self) { tag in
//                            FilterTagView(text: tag)
//                        }
//                    }
//                    .padding(.horizontal)
//                }
//                .padding(.bottom, 8)
//            }
//            
//            // Content
//            if searchViewModel.isLoading && searchViewModel.shifts.isEmpty {
//                Spacer()
//                ProgressView("Loading shifts...")
//                Spacer()
//            } else if let errorMessage = searchViewModel.errorMessage {
//                Spacer()
//                Text(errorMessage)
//                    .foregroundColor(.red)
//                    .multilineTextAlignment(.center)
//                    .padding()
//                Spacer()
//            } else if filteredShifts.isEmpty {
//                Spacer()
//                VStack {
//                    Image(systemName: "magnifyingglass")
//                        .font(.system(size: 50))
//                        .foregroundColor(.gray)
//                    Text("No shifts found")
//                        .font(.title2)
//                        .foregroundColor(.gray)
//                    Text("Try adjusting your filters")
//                        .font(.caption)
//                        .foregroundColor(.gray)
//                }
//                Spacer()
//            } else {
//                // Shifts List
//                List {
//                    ForEach(filteredShifts.filter({ $0.userId != profileModel.user?.uid }), id: \.id) { shift in
//                        ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
//                            .swipeActions(edge: .trailing) {
//                                Button {
//                                    selectedShift = shift
//                                } label: {
//                                    Label("Request Trade", systemImage: "arrow.up.arrow.down")
//                                }
//                                .tint(.blue)
//                            }
//                        
//                        if shift == searchViewModel.shifts.last {
//                            ProgressView()
//                                .onAppear {
//                                    searchViewModel.loadMoreShifts()
//                                }
//                        }
//                    }
//                }
//                .clipShape(RoundedRectangle(cornerRadius: 10))
//                .padding()
//                .listStyle(.plain)
//            }
//        }
//        .refreshable {
//            if searchViewModel.lastDocument != nil {
//                searchViewModel.loadMoreShifts()
//            }
//        }
//        .searchable(text: $searchViewModel.searchText, prompt: "Search")
//        .backgroundColour()
//        .navigationTitle("Search Shifts")
//        .toolbar(content: {
//            ToolbarItem(placement: .topBarTrailing) {
//                Button {
//                    showFilters.toggle()
//                } label: {
//                    Image(systemName: "line.3.horizontal.decrease.circle")
//                        .foregroundColor(.white)
//                }
//            }
//        })
//        .sheet(isPresented: $showFilters) {
//            NavigationStack {
//                FilterView(viewModel: searchViewModel)
//            }
//        }
//        .sheet(item: $selectedShift) { shift in
//            NavigationStack {
//                ShiftTradeView(searchViewModel: searchViewModel, tradedShift: shift)
//                    .environmentObject(profileModel)
//            }
//        }
//
//    }
//    
//    private var hasActiveFilters: Bool {
//        searchViewModel.selectedLand != nil ||
//        (searchViewModel.selectedLocation != nil && searchViewModel.selectedLocation != "All")
////        searchViewModel.selectedStatus != "All"
//    }
//    
//    private var activeFilterTags: [String] {
//        var tags: [String] = []
//        
//        if let selectedLand = searchViewModel.selectedLand {
//            tags.append("Land: \(selectedLand.id.replacingOccurrences(of: "_", with: " "))")
//        }
//        
//        if let selectedLocation = searchViewModel.selectedLocation, selectedLocation != "All" {
//            tags.append("Location: \(selectedLocation)")
//        }
//        
////        if searchViewModel.selectedStatus != "All" {
////            tags.append("Status: \(searchViewModel.selectedStatus)")
////        }
//        
//        return tags
//    }
//}


struct SearchView: View {
    @EnvironmentObject var profileModel: ProfileModel
    @StateObject var searchViewModel = SearchViewModel()
    @State private var showFilters = false
    @State private var selectedShift: Shift? = nil
    
    var filteredShifts: [Shift] {
        if searchViewModel.searchText.isEmpty {
            return searchViewModel.shifts
        } else {
            return searchViewModel.shifts.filter { shift in
                shift.land.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
                shift.location.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
                shift.userName.localizedCaseInsensitiveContains(searchViewModel.searchText)
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Clear All button
            HStack {
                Spacer()
                if hasActiveFilters {
                    Button("Clear All") {
                        Task { await searchViewModel.clearFilters() }
                    }
                    .foregroundColor(.red)
                    .font(.caption)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            
            // Active filters tags
            if hasActiveFilters {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(activeFilterTags, id: \.self) { tag in
                            FilterTagView(text: tag)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 8)
            }
            
            // Content states
            if searchViewModel.isLoading && searchViewModel.shifts.isEmpty {
                Spacer()
                ProgressView("Loading shifts...")
                Spacer()
            } else if let errorMessage = searchViewModel.errorMessage {
                Spacer()
                Text(errorMessage)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                Spacer()
            } else if filteredShifts.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No shifts found")
                        .font(.title2)
                        .foregroundColor(.gray)
                    Text("Try adjusting your filters")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                // Shifts list
                List {
                    ForEach(filteredShifts.filter { $0.userId != profileModel.user?.uid }, id: \.id) { shift in
                        ShiftRowView(
                            shift: shift,
                            showHubIdButton: false,
                            isEditMode: .constant(false)
                        )
                        .listRowBackground(Color.white.opacity(0.1))
                        .swipeActions(edge: .trailing) {
                            Button {
                                selectedShift = shift
                            } label: {
                                Label("Request Trade", systemImage: "arrow.up.arrow.down")
                            }
                            .tint(.blue)
                        }
                        
                        // Pagination loader
                        if shift == searchViewModel.shifts.last {
                            ProgressView()
                                .listRowBackground(Color.white.opacity(0.1))
                                .onAppear { searchViewModel.loadMoreShifts() }
                        }
                    }
                }
                .listStyle(.insetGrouped)               // Rounded grouped style
                .scrollContentBackground(.hidden)       // Show your blue background
                .background(Color.clear)
//                .padding(.horizontal)
            }
        }
        .refreshable {
            if searchViewModel.lastDocument != nil {
                searchViewModel.loadMoreShifts()
            }
        }
        .searchable(text: $searchViewModel.searchText, prompt: "Search")
        .backgroundColour()
        .navigationTitle("Search Shifts")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showFilters.toggle()
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .foregroundColor(.white)
                }
            }
        }
        .sheet(isPresented: $showFilters) {
            NavigationStack {
                FilterView(viewModel: searchViewModel)
            }
        }
        .sheet(item: $selectedShift) { shift in
            NavigationStack {
                ShiftTradeView(searchViewModel: searchViewModel, tradedShift: shift)
                    .environmentObject(profileModel)
            }
        }
    }
    
    // MARK: - Helpers
    
    private var hasActiveFilters: Bool {
        searchViewModel.selectedLand != nil ||
        (searchViewModel.selectedLocation != nil && searchViewModel.selectedLocation != "All")
    }
    
    private var activeFilterTags: [String] {
        var tags: [String] = []
        if let selectedLand = searchViewModel.selectedLand {
            tags.append("Land: \(selectedLand.id.replacingOccurrences(of: "_", with: " "))")
        }
        if let selectedLocation = searchViewModel.selectedLocation, selectedLocation != "All" {
            tags.append("Location: \(selectedLocation)")
        }
        return tags
    }
}



struct FilterView: View {
    @ObservedObject var viewModel: SearchViewModel
    @EnvironmentObject var landManager: LandManager
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        Form {
            Section(header: Text("Location Filters")) {
                Picker("Land", selection: $viewModel.selectedLand) {
                    Text("All").tag(nil as Land?)
                    
                    ForEach(landManager.lands, id: \.id) { land in
                        Text(land.id.replacingOccurrences(of: "_", with: " "))
                            .tag(Optional(land))
                    }
                }
                .onChange(of: viewModel.selectedLand) {
                    viewModel.selectedLocation = "All"
                }
                
                // Only show location picker if a land is selected
                if viewModel.selectedLand != nil && !viewModel.availableLocations.isEmpty {
                    Picker("Location", selection: $viewModel.selectedLocation) {
                        ForEach(viewModel.availableLocations, id: \.self) { location in
                            Text(location).tag(Optional(location))
                        }
                    }
                    .onChange(of: viewModel.selectedLand) {
                        viewModel.selectedLocation = "All"
                    }
                }
            }
            
//            Section(header: Text("Status Filter")) {
//                Picker("Status", selection: $viewModel.selectedStatus) {
//                    ForEach(viewModel.availableStatuses, id: \.self) { status in
//                        Text(status.capitalized).tag(status)
//                    }
//                }
//            }
            
            Section(header: Text("Sort Options")) {
                Toggle("Sort by Date (Newest First)", isOn: $viewModel.sortByDateDescending)
            }
            
            Section {
                Button("Clear All Filters") {
                    Task {
                        await viewModel.clearFilters()
                    }
                }
                .foregroundColor(.red)
            }
        }
        .onDisappear {
            Task {
                await viewModel.applyFilters()
            }
        }
        .navigationTitle("Filters")
        .navigationBarItems(
            leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }
        )
    }
}

