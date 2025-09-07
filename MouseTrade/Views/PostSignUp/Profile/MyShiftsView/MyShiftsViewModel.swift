import FirebaseFirestore
import SwiftUI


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
