//// MARK: Version
//import SwiftUI
//import FirebaseFirestore
//
//
//@MainActor
//class SearchViewModel: ObservableObject {
//    @Published var shifts: [Shift] = []
//    @Published var isLoading = false
//    @Published var isLoadingMore = false  // Add this for pagination loading
//    @Published var errorMessage: String?
//    @Published var hasMoreShifts = true   // Track if more shifts are available
//    
//    // Filter properties
//    @Published var selectedLand: Land? = nil
//    @Published var selectedLocation: String? = "All"
//    @Published var sortByDateDescending: Bool = false
//    @Published var specificDate: Date? = nil
//    @Published var minDurationTime: Int = 0
//    @Published var maxDurationTime: Int = 14
//    @Published var searchText: String = ""
//    
//    // New: Week filtering
////    @Published var filterToSpecificWeek: Bool = false
//    @Published var selectedWeekDate: Date = Date()
//    
//    // Available trade options cache
//    @Published var availableTradeOptions: [(availableShift: Shift, userShifts: [Shift])] = []
//    
//    var availableLocations: [String] {
//        guard let selectedLand = selectedLand else { return [] }
//        return ["All"] + (selectedLand.locations ?? [])
//    }
//    
//    var lastDocument: DocumentSnapshot?
//    private let pageSize = 5
//    private let shiftManager = ShiftManager.shared
//    private let shiftTradeManager = ShiftTradeManager.shared
//    private let landManager = LandManager.shared
//    
//    init() {
//        Task {
//            await loadShifts()
//        }
//    }
//    
//    func loadShifts() async {
//        // Reset pagination state for fresh load
//        lastDocument = nil
//        hasMoreShifts = true
//        await searchShifts(loadMore: false)
//    }
//    
//    func loadMoreShifts() {
//        guard hasMoreShifts && !isLoadingMore else { return }
//        
//        Task {
//            await searchShifts(loadMore: true)
//        }
//    }
//    
//    @MainActor
//    private func searchShifts(loadMore: Bool) async {
//        // Prevent multiple concurrent loads
//        if loadMore {
//            guard !isLoadingMore else { return }
//            isLoadingMore = true
//        } else {
//            guard !isLoading else { return }
//            isLoading = true
//        }
//        
//        errorMessage = nil
//        
//        do {
//            let land = selectedLand
//            let location = selectedLocation == "All" || selectedLocation == nil ? nil : selectedLocation
//            
//            // Apply week filtering if enabled
//            let dateFilter = specificDate
////            if filterToSpecificWeek {
////                dateFilter = selectedWeekDate
////            }
//            
//            let result = try await shiftManager.getAllShifts(
//                dateDescending: sortByDateDescending,
//                forLand: land?.id,
//                location: location,
//                status: "available",
//                specificDate: dateFilter,
//                minDurationTime: minDurationTime,
//                maxDurationTime: maxDurationTime,
//                count: pageSize,
//                lastDocument: loadMore ? lastDocument : nil
//            )
//            
//            let filteredShifts = result.items
//            
//            // Apply week filtering post-fetch if needed
////            if filterToSpecificWeek {
////                let weekBoundaries = ShiftTradeManager.getWeekBoundaries(for: selectedWeekDate)
////                filteredShifts = filteredShifts.filter { shift in
////                    shift.date >= weekBoundaries.start && shift.date <= weekBoundaries.end
////                }
////            }
//            
//            // Update shifts array
//            if loadMore {
//                // Append new results, avoiding duplicates
//                let newShifts = filteredShifts.filter { newShift in
//                    !shifts.contains { $0.id == newShift.id }
//                }
//                shifts.append(contentsOf: newShifts)
//            } else {
//                shifts = filteredShifts
//                print("Search model shifts count: \(shifts.count)")
//            }
//            
//            // Update pagination state
//            lastDocument = result.lastDocument
//            hasMoreShifts = result.items.count == pageSize && result.lastDocument != nil
//            
//        } catch {
//            errorMessage = "Failed to load shifts: \(error.localizedDescription)"
//        }
//        
//        // Reset loading states
//        isLoading = false
//        isLoadingMore = false
//    }
//    
//    /// Load available trade options for the current user
//    func loadTradeOptions(for userId: String) async {
//        do {
//            // Load pending pairs first
//            try await shiftTradeManager.loadPendingPairs()
//            
//            let userShiftsResult = try await shiftManager.getMyOriginalShifts(currentUserId: userId)
//            
//
//            let availableUserShifts = try await shiftTradeManager.getAvailableShiftsForTrading(
//                userShifts: userShiftsResult.shifts,
//                userId: userId
//            )
//            
//            // Get valid trade combinations
//            let tradeOptions = shiftTradeManager.getValidTradeOptions(
//                availableShifts: shifts,
//                userShifts: availableUserShifts,
//                userId: userId
//            )
//            
//            await MainActor.run {
//                self.availableTradeOptions = tradeOptions
//            }
//            
//        } catch {
//            await MainActor.run {
//                self.errorMessage = "Failed to load trade options: \(error.localizedDescription)"
//            }
//        }
//    }
//    
//    func applyFilters() async {
//        lastDocument = nil
//        hasMoreShifts = true
//        await loadShifts()
//    }
//    
//    func refreshData() {
//        Task {
//            await loadShifts()
//        }
//    }
//    
//    func clearFilters() async {
//        selectedLand = nil
//        selectedLocation = nil
//        specificDate = nil
//        minDurationTime = 0
//        maxDurationTime = 14
//        searchText = ""
//        sortByDateDescending = false
////        filterToSpecificWeek = false
//        selectedWeekDate = Date()
//        await applyFilters()
//    }
//    
//    // Method to check if should load more when scrolling
//    func shouldLoadMore(currentShift: Shift) -> Bool {
//        guard let lastShift = shifts.last else { return false }
//        return lastShift.id == currentShift.id && hasMoreShifts && !isLoadingMore
//    }
//    
//    // Helper to check if a shift has valid trade options
//    func hasValidTradeOptions(for shift: Shift, userId: String) -> Bool {
//        return availableTradeOptions.contains { option in
//            option.availableShift.id == shift.id && !option.userShifts.isEmpty
//        }
//    }
//    
//    // Get user shifts that can be traded for a specific shift
//    func getUserShiftsForTrade(with shift: Shift) -> [Shift] {
//        return availableTradeOptions.first { $0.availableShift.id == shift.id }?.userShifts ?? []
//    }
//}
//
//
//
//struct SearchView: View {
//    @EnvironmentObject var profileModel: ProfileModel
//    @StateObject var searchViewModel = SearchViewModel()
//    @State private var showFilters = false
//    @State private var selectedShift: Shift? = nil
//    
//    var filteredShifts: [Shift] {
//        let baseShifts = searchViewModel.shifts.filter { $0.userId != profileModel.user?.uid }
//        
//        if searchViewModel.searchText.isEmpty {
//            return baseShifts
//        } else {
//            return baseShifts.filter { shift in
//                shift.land.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
//                shift.location.localizedCaseInsensitiveContains(searchViewModel.searchText) ||
//                shift.userName.localizedCaseInsensitiveContains(searchViewModel.searchText)
//            }
//        }
//    }
//    
//    var body: some View {
//        VStack(spacing: 0) {
//            // Clear All button
//            HStack {
//                Spacer()
//                if hasActiveFilters {
//                    Button("Clear All") {
//                        Task { await searchViewModel.clearFilters() }
//                    }
//                    .foregroundColor(.red)
//                    .font(.caption)
//                }
//            }
//            .padding(.horizontal)
//            .padding(.vertical, 8)
//            
//            // Active filters tags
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
//            // Content states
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
//                VStack(spacing: 8) {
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
//                // Shifts list
//                List {
//                    ForEach(filteredShifts, id: \.id) { shift in
//                        ShiftRowWithTradeInfo(
//                            shift: shift,
//                            searchViewModel: searchViewModel,
//                            currentUserId: profileModel.user?.uid ?? ""
//                        )
//                        .listRowBackground(Color.white.opacity(0.1))
//                        .swipeActions(edge: .trailing) {
//                            Button {
//                                selectedShift = shift
//                            } label: {
//                                Label("Request Trade", systemImage: "arrow.up.arrow.down")
//                            }
//                            .tint(.blue)
//                        }
//                        .onAppear {
//                            // Trigger pagination when scrolling reaches the last item
//                            if searchViewModel.shouldLoadMore(currentShift: shift) {
//                                searchViewModel.loadMoreShifts()
//                            }
//                        }
//                    }
//                    
//                    // Loading indicator for pagination
//                    if searchViewModel.isLoadingMore {
//                        HStack {
//                            Spacer()
//                            ProgressView()
//                                .scaleEffect(0.8)
//                            Text("Loading more shifts...")
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                            Spacer()
//                        }
//                        .listRowBackground(Color.white.opacity(0.1))
//                        .padding(.vertical, 8)
//                    }
//                    
//                    // End of results indicator
//                    if !searchViewModel.hasMoreShifts && searchViewModel.shifts.count > 0 {
//                        HStack {
//                            Spacer()
//                            Text("No more shifts to load")
//                                .font(.caption)
//                                .foregroundColor(.secondary)
//                            Spacer()
//                        }
//                        .listRowBackground(Color.white.opacity(0.1))
//                        .padding(.vertical, 8)
//                    }
//                }
//                .listStyle(.insetGrouped)
//                .scrollContentBackground(.hidden)
//                .background(Color.clear)
//            }
//        }
//        .refreshable {
//            searchViewModel.refreshData()
//        }
//        .searchable(text: $searchViewModel.searchText, prompt: "Search")
//        .backgroundColour()
//        .navigationTitle("Search Shifts")
//        .toolbar {
//            ToolbarItem(placement: .topBarTrailing) {
//                Button {
//                    showFilters.toggle()
//                } label: {
//                    Image(systemName: "line.3.horizontal.decrease.circle")
//                        .foregroundColor(.white)
//                }
//            }
//        }
//        .onAppear {
//            let userId = profileModel.user?.uid ?? ""
//            Task {
//                await searchViewModel.loadTradeOptions(for: userId)
//            }
//        }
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
//    }
//    
//    // MARK: - Helpers
//    
//    private var hasActiveFilters: Bool {
//        searchViewModel.selectedLand != nil ||
//        (searchViewModel.selectedLocation != nil && searchViewModel.selectedLocation != "All") ||
////        searchViewModel.filterToSpecificWeek ||
//        searchViewModel.specificDate != nil
//    }
//    
//    private var activeFilterTags: [String] {
//        var tags: [String] = []
//        if let selectedLand = searchViewModel.selectedLand {
//            tags.append("Land: \(selectedLand.id.replacingOccurrences(of: "_", with: " "))")
//        }
//        if let selectedLocation = searchViewModel.selectedLocation, selectedLocation != "All" {
//            tags.append("Location: \(selectedLocation)")
//        }
//        if let specificDate = searchViewModel.specificDate {
//            let formatter = DateFormatter()
//            formatter.dateStyle = .medium
//            tags.append("Date: \(formatter.string(from: specificDate))")
//        }
////        if searchViewModel.filterToSpecificWeek {
////            tags.append("Week: \(searchViewModel.selectedWeekDate.weekRangeString)")
////        }
//        
//        return tags
//    }
//}
//// MARK: - Enhanced Shift Row with Trade Information
//
struct ShiftRowWithTradeInfo: View {
    let shift: Shift
    let searchViewModel: SearchViewModel
    let currentUserId: String
    
    private var canTrade: Bool {
        searchViewModel.hasValidTradeOptions(for: shift, userId: currentUserId)
    }
    
    private var userShiftsForTrade: [Shift] {
        searchViewModel.getUserShiftsForTrade(with: shift)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
            
            // Week and trade info
            HStack {
                Text("⬅️ Swipe to trade")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                // Week information
                HStack {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(shift.date.weekRangeString)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
//                Spacer()
            }
        }
    }
}
//
//// MARK: - Enhanced Filter View
//
//struct FilterView: View {
//    @ObservedObject var viewModel: SearchViewModel
//    @EnvironmentObject var landManager: LandManager
//    @Environment(\.presentationMode) var presentationMode
//    
//    var body: some View {
//        Form {
//            Section(header: Text("Location Filters")) {
//                Picker("Land", selection: $viewModel.selectedLand) {
//                    Text("All").tag(nil as Land?)
//                    
//                    ForEach(landManager.lands, id: \.id) { land in
//                        Text(land.id.replacingOccurrences(of: "_", with: " "))
//                            .tag(Optional(land))
//                    }
//                }
//                .onChange(of: viewModel.selectedLand) {
//                    viewModel.selectedLocation = "All"
//                }
//                
//                if viewModel.selectedLand != nil && !viewModel.availableLocations.isEmpty {
//                    Picker("Location", selection: $viewModel.selectedLocation) {
//                        ForEach(viewModel.availableLocations, id: \.self) { location in
//                            Text(location).tag(Optional(location))
//                        }
//                    }
//                    .onChange(of: viewModel.selectedLand) {
//                        viewModel.selectedLocation = "All"
//                    }
//                }
//            }
//            
//            Section(header: Text("Date Filters")) {
//                DatePicker(
//                    "Select a specific date",
//                    selection: Binding(
//                        get: { viewModel.specificDate ?? Date() },
//                        set: { viewModel.specificDate = $0 }
//                    ),
//                    displayedComponents: .date
//                )
//            }
//            
//            Section(header: Text("Duration")) {
//                HStack {
//                    VStack {
//                        Text("Min Length")
//                        
//                        Picker("Min Length", selection: $viewModel.minDurationTime) {
//                            ForEach(0..<14, id: \.self) { length in
//                                Text("\(length)").tag(length)
//                            }
//                        }
//                        .scrollContentBackground(.hidden)
//                        .pickerStyle(WheelPickerStyle())
//                    }
//                    
//                    VStack {
//                        Text("Max Length")
//                        
//                        Picker("Max Length", selection: $viewModel.maxDurationTime) {
//                            ForEach(0..<14, id: \.self) { length in
//                                Text("\(length)").tag(length)
//                            }
//                        }
//                        .scrollContentBackground(.hidden)
//                        .pickerStyle(WheelPickerStyle())
//                    }
//                }
//            }
//            
//            Section(header: Text("Sort Options")) {
//                Toggle("Sort by Date (Newest First)", isOn: $viewModel.sortByDateDescending)
//            }
//            
//            Section {
//                Button("Clear All Filters") {
//                    Task {
//                        await viewModel.clearFilters()
//                    }
//                }
//                .foregroundColor(.red)
//            }
//        }
//        .onDisappear {
//            Task {
//                await viewModel.applyFilters()
//            }
//        }
//        .navigationTitle("Filters")
//        .navigationBarItems(
//            leading: Button("Cancel") {
//                presentationMode.wrappedValue.dismiss()
//            }
//        )
//    }
//}



// MARK: SearchViewModel with Time Filtering
import SwiftUI
import FirebaseFirestore

@MainActor
class SearchViewModel: ObservableObject {
    @Published var shifts: [Shift] = []
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?
    @Published var hasMoreShifts = true
    
    // Filter properties
    @Published var selectedLand: Land? = nil
    @Published var selectedLocation: String? = "All"
    @Published var sortByDateDescending: Bool = false
    @Published var specificDate: Date? = nil
    @Published var minDurationTime: Int = 0
    @Published var maxDurationTime: Int = 14
    @Published var searchText: String = ""
    
    // NEW: Start time filtering
    @Published var startTime: Date? = nil
    @Published var endTime: Date? = nil
    @Published var enableTimeFiltering: Bool = false
    
    @Published var selectedWeekDate: Date = Date()
    @Published var availableTradeOptions: [(availableShift: Shift, userShifts: [Shift])] = []
    
    var availableLocations: [String] {
        guard let selectedLand = selectedLand else { return [] }
        return ["All"] + (selectedLand.locations ?? [])
    }
    
    var lastDocument: DocumentSnapshot?
    private let pageSize = 5
    private let shiftManager = ShiftManager.shared
    private let shiftTradeManager = ShiftTradeManager.shared
    private let landManager = LandManager.shared
    
    init() {
        Task {
            await loadShifts()
        }
    }
    
    func loadShifts() async {
        lastDocument = nil
        hasMoreShifts = true
        await searchShifts(loadMore: false)
    }
    
    func loadMoreShifts() {
        guard hasMoreShifts && !isLoadingMore else { return }
        
        Task {
            await searchShifts(loadMore: true)
        }
    }
    
    @MainActor
    private func searchShifts(loadMore: Bool) async {
        if loadMore {
            guard !isLoadingMore else { return }
            isLoadingMore = true
        } else {
            guard !isLoading else { return }
            isLoading = true
        }
        
        errorMessage = nil
        
        do {
            let land = selectedLand
            let location = selectedLocation == "All" || selectedLocation == nil ? nil : selectedLocation
            
            let dateFilter = specificDate
            var startTimeFilter: Date? = nil
            var endTimeFilter: Date? = nil
            
            // Apply time filtering if enabled
            if enableTimeFiltering {
                startTimeFilter = startTime
                endTimeFilter = endTime
            }
            
            let result = try await shiftManager.getAllShifts(
                dateDescending: sortByDateDescending,
                forLand: land?.id,
                location: location,
                status: "available",
                specificDate: dateFilter,
                startTime: startTimeFilter,
                endTime: endTimeFilter,
                minDurationTime: minDurationTime,
                maxDurationTime: maxDurationTime,
                count: pageSize,
                lastDocument: loadMore ? lastDocument : nil
            )
            
            let filteredShifts = result.items
            
            if loadMore {
                let newShifts = filteredShifts.filter { newShift in
                    !shifts.contains { $0.id == newShift.id }
                }
                shifts.append(contentsOf: newShifts)
            } else {
                shifts = filteredShifts
                print("Search model shifts count: \(shifts.count)")
            }
            
            lastDocument = result.lastDocument
            hasMoreShifts = result.items.count == pageSize && result.lastDocument != nil
            
        } catch {
            errorMessage = "Failed to load shifts: \(error.localizedDescription)"
        }
        
        isLoading = false
        isLoadingMore = false
    }
    
    func loadTradeOptions(for userId: String) async {
        do {
            try await shiftTradeManager.loadPendingPairs()
            
            let userShiftsResult = try await shiftManager.getMyOriginalShifts(currentUserId: userId)
            
            let availableUserShifts = try await shiftTradeManager.getAvailableShiftsForTrading(
                userShifts: userShiftsResult.shifts,
                userId: userId
            )
            
            let tradeOptions = shiftTradeManager.getValidTradeOptions(
                availableShifts: shifts,
                userShifts: availableUserShifts,
                userId: userId
            )
            
            await MainActor.run {
                self.availableTradeOptions = tradeOptions
            }
            
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to load trade options: \(error.localizedDescription)"
            }
        }
    }
    
    func applyFilters() async {
        lastDocument = nil
        hasMoreShifts = true
        await loadShifts()
    }
    
    func refreshData() {
        Task {
            await loadShifts()
        }
    }
    
    func clearFilters() async {
        selectedLand = nil
        selectedLocation = nil
        specificDate = nil
        minDurationTime = 0
        maxDurationTime = 14
        searchText = ""
        sortByDateDescending = false
        selectedWeekDate = Date()
        // Clear time filters
        enableTimeFiltering = false
        startTime = nil
        endTime = nil
        await applyFilters()
    }
    
    func shouldLoadMore(currentShift: Shift) -> Bool {
        guard let lastShift = shifts.last else { return false }
        return lastShift.id == currentShift.id && hasMoreShifts && !isLoadingMore
    }
    
    func hasValidTradeOptions(for shift: Shift, userId: String) -> Bool {
        return availableTradeOptions.contains { option in
            option.availableShift.id == shift.id && !option.userShifts.isEmpty
        }
    }
    
    func getUserShiftsForTrade(with shift: Shift) -> [Shift] {
        return availableTradeOptions.first { $0.availableShift.id == shift.id }?.userShifts ?? []
    }
}

// MARK: - Updated Filter View with Time Filtering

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
            
            Section(header: Text("Date & Time Filters")) {
                DatePicker(
                    "Select a specific date",
                    selection: Binding(
                        get: { viewModel.specificDate ?? Date() },
                        set: { viewModel.specificDate = $0 }
                    ),
                    displayedComponents: .date
                )
                
                // NEW: Time filtering section
                Toggle("Filter by Start Time", isOn: $viewModel.enableTimeFiltering)
                
                if viewModel.enableTimeFiltering {
                    DatePicker(
                        "Start Time",
                        selection: Binding(
                            get: { viewModel.startTime ?? Date() },
                            set: { viewModel.startTime = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    
                    DatePicker(
                        "End Time",
                        selection: Binding(
                            get: { viewModel.endTime ?? Date() },
                            set: { viewModel.endTime = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    
                    Text("Shows shifts that start between these times")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if !viewModel.enableTimeFiltering {
                Section(header: Text("Duration")) {
                    HStack {
                        VStack {
                            Text("Min Length")
                            
                            Picker("Min Length", selection: $viewModel.minDurationTime) {
                                ForEach(0..<14, id: \.self) { length in
                                    Text("\(length)").tag(length)
                                }
                            }
                            .scrollContentBackground(.hidden)
                            .pickerStyle(WheelPickerStyle())
                        }
                        
                        VStack {
                            Text("Max Length")
                            
                            Picker("Max Length", selection: $viewModel.maxDurationTime) {
                                ForEach(0..<14, id: \.self) { length in
                                    Text("\(length)").tag(length)
                                }
                            }
                            .scrollContentBackground(.hidden)
                            .pickerStyle(WheelPickerStyle())
                        }
                    }
                }
            }
            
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
//        .onDisappear {
//            Task {
//                await viewModel.applyFilters()
//            }
//        }
        .navigationTitle("Filters")
        .navigationBarItems(
            leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            }, trailing: Button(action: {
                Task {
                    await viewModel.applyFilters()
                }
            }, label: {
                Text("Apply filters").bold()
            })
        )
    }
}

// MARK: - Updated SearchView with Time Filter Tags

struct SearchView: View {
    @EnvironmentObject var profileModel: ProfileModel
    @StateObject var searchViewModel = SearchViewModel()
    @State private var showFilters = false
    @State private var selectedShift: Shift? = nil
    
    var filteredShifts: [Shift] {
        let baseShifts = searchViewModel.shifts.filter { $0.userId != profileModel.user?.uid }
        
        if searchViewModel.searchText.isEmpty {
            return baseShifts
        } else {
            return baseShifts.filter { shift in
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
                    ForEach(filteredShifts, id: \.id) { shift in
                        ShiftRowWithTradeInfo(
                            shift: shift,
                            searchViewModel: searchViewModel,
                            currentUserId: profileModel.user?.uid ?? ""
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
                        .onAppear {
                            if searchViewModel.shouldLoadMore(currentShift: shift) {
                                searchViewModel.loadMoreShifts()
                            }
                        }
                    }
                    
                    if searchViewModel.isLoadingMore {
                        HStack {
                            Spacer()
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Loading more shifts...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                        .padding(.vertical, 8)
                    }
                    
                    if !searchViewModel.hasMoreShifts && searchViewModel.shifts.count > 0 {
                        HStack {
                            Spacer()
                            Text("No more shifts to load")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                        .padding(.vertical, 8)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
        }
        .refreshable {
            searchViewModel.refreshData()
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
        .onAppear {
            let userId = profileModel.user?.uid ?? ""
            Task {
                await searchViewModel.loadTradeOptions(for: userId)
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
        (searchViewModel.selectedLocation != nil && searchViewModel.selectedLocation != "All") ||
        searchViewModel.specificDate != nil ||
        searchViewModel.enableTimeFiltering
    }
    
    private var activeFilterTags: [String] {
        var tags: [String] = []
        if let selectedLand = searchViewModel.selectedLand {
            tags.append("Land: \(selectedLand.id.replacingOccurrences(of: "_", with: " "))")
        }
        if let selectedLocation = searchViewModel.selectedLocation, selectedLocation != "All" {
            tags.append("Location: \(selectedLocation)")
        }
        if let specificDate = searchViewModel.specificDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            tags.append("Date: \(formatter.string(from: specificDate))")
        }
        
        // NEW: Time filter tags
        if searchViewModel.enableTimeFiltering {
            let timeFormatter = DateFormatter()
            timeFormatter.timeStyle = .short
            
            var timeTag = "Time: "
            if let startTime = searchViewModel.startTime {
                timeTag += timeFormatter.string(from: startTime)
            } else {
                timeTag += "Any"
            }
            
            if let endTime = searchViewModel.endTime {
                timeTag += " - \(timeFormatter.string(from: endTime))"
            }
            
            tags.append(timeTag)
        }
        
        return tags
    }
}
