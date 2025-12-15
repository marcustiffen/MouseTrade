import Foundation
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
    @Published var sortByDateDescending: Bool = true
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
            
            let newShifts = result.items
            
            if loadMore {
                // Remove any potential duplicates when loading more
                let filteredNewShifts = newShifts.filter { newShift in
                    !shifts.contains { $0.id == newShift.id }
                }
                shifts.append(contentsOf: filteredNewShifts)
                print("Loaded \(filteredNewShifts.count) more shifts. Total: \(shifts.count)")
            } else {
                shifts = newShifts
                print("Initial load: \(shifts.count) shifts")
            }
            
            // Update pagination state
            lastDocument = result.lastDocument
            
            // More robust hasMoreShifts logic
            if enableTimeFiltering {
                // When time filtering is active, we need to be more conservative
                // We have more shifts if:
                // 1. We got a lastDocument back (indicating more docs in Firestore), AND
                // 2. We got at least some results from this query (not empty)
                hasMoreShifts = result.lastDocument != nil && !newShifts.isEmpty
            } else {
                // Standard pagination: more shifts if we got the full page size and have a lastDocument
                hasMoreShifts = newShifts.count == pageSize && result.lastDocument != nil
            }
            
            print("hasMoreShifts: \(hasMoreShifts), lastDocument exists: \(result.lastDocument != nil)")
            
        } catch {
            errorMessage = "Failed to load shifts: \(error.localizedDescription)"
            print("Error loading shifts: \(error)")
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
