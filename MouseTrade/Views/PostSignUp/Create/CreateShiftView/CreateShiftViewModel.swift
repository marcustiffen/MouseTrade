//import Foundation
//import SwiftUI
//
//
//@MainActor
//class CreateTradeViewModel: ObservableObject {
//    
//    @Published var isLoading = false
//    @Published var errorMessage: String?
//    @Published var isCreatingShift = false
//    @Published var showAlert = false
//    @Published var alertMessage = ""
//    @Published var alertTitle = "Shift Creation"
//    
//    // Form state
//    @Published var selectedLand: Land? = nil
//    @Published var selectedLocation: String? = nil
//    @Published var selectedDate = Date()
//    @Published var duration: Double = 0.0
//    
//    private let shiftManager = ShiftManager.shared
//    
//    var availableLocations: [String] {
//        selectedLand?.locations ?? []
//    }
//    
//    var isFormValid: Bool {
//        selectedLand != nil &&
//        selectedLocation != nil &&
//        !selectedLocation!.isEmpty &&
//        duration > 0.0 &&
//        selectedDate > Date()
//    }
//    
//    func onLandChanged() {
//        // Reset location when land changes
//        selectedLocation = nil
//    }
//    
//    func createShift(userId: String, userName: String, hubId: String) async {
//        guard let selectedLand = selectedLand,
//              let selectedLocation = selectedLocation else {
//            showError("Please select both land and location")
//            return
//        }
//        
//        guard selectedDate > Date() else {
//            showError("Please select a future date")
//            return
//        }
//        
//        isCreatingShift = true
//        
//        do {
//            let newShift = Shift(userId: userId, userName: userName, hubId: hubId, land: selectedLand.id, location: selectedLocation, date: selectedDate, duration: duration, status: "available", acceptedBy: nil)
//            
//            try await shiftManager.createNewShift(shift: newShift)
//            
//            showSuccess("Shift created successfully!")
//            
//        } catch {
//            showError("Error creating shift: \(error.localizedDescription)")
//        }
//        
//        isCreatingShift = false
//    }
//    
//    
//    private func showError(_ message: String) {
//        alertTitle = "Error"
//        alertMessage = message
//        showAlert = true
//    }
//    
//    private func showSuccess(_ message: String) {
//        alertTitle = "Success"
//        alertMessage = message
//        showAlert = true
//    }
//    
//    func resetForm() {
//        selectedLand = nil
//        selectedLocation = nil
//        selectedDate = Date()
//        errorMessage = nil
//        alertMessage = ""
//        showAlert = false
//    }
//}

import Foundation
import SwiftUI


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
    @Published var selectedTimeZone: TimeZone = TimeZone.current
    
    private let shiftManager = ShiftManager.shared
    
    var availableLocations: [String] {
        selectedLand?.locations ?? []
    }
    
    var timeZones: [TimeZone] {
        return TimeZone.knownTimeZoneIdentifiers.compactMap { TimeZone(identifier: $0) }.sorted {
            $0.identifier < $1.identifier
        }
    }
    
    var isFormValid: Bool {
        selectedLand != nil &&
        selectedLocation != nil &&
        !selectedLocation!.isEmpty &&
        duration > 0.0 &&
        adjustedDateForTimeZone > Date()
    }
    
    // Convert the selected date to the chosen timezone
    var adjustedDateForTimeZone: Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents(in: selectedTimeZone, from: selectedDate)
        return calendar.date(from: components) ?? selectedDate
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
        
        let finalDate = adjustedDateForTimeZone
        guard finalDate > Date() else {
            showError("Please select a future date and time")
            return
        }
        
        isCreatingShift = true
        
        do {
            let newShift = Shift(
                userId: userId,
                userName: userName,
                hubId: hubId,
                land: selectedLand.id,
                location: selectedLocation,
                date: finalDate,
                duration: duration,
                status: "available",
                acceptedBy: nil
            )
            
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
        selectedTimeZone = TimeZone.current
        duration = 0.0
        errorMessage = nil
        alertMessage = ""
        showAlert = false
    }
}
