import Foundation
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
