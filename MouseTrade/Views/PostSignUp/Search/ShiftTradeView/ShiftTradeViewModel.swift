import Foundation
import SwiftUI

@MainActor
class ShiftTradeViewModel: ObservableObject {
    
    @Published var selectedOfferShift: Shift?
    @Published var userShifts: [Shift] = []
    @Published var availableUserShifts: [Shift] = [] // Filtered shifts for the specific target
    @Published var isLoading = false
    @Published var showingAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    @Published var weekValidationMessage = ""
    
    private let shiftTradeManager = ShiftTradeManager.shared
    private let shiftManager = ShiftManager.shared
    private let notificationManager = NotificationManager.shared
    
    var isTradeRequestValid: Bool {
        selectedOfferShift != nil && !isLoading && weekValidationMessage.isEmpty
    }
    
    var hasAvailableShifts: Bool {
        !availableUserShifts.isEmpty
    }
    
    func toggleShiftSelection(_ shift: Shift, targetShift: Shift) {
        if selectedOfferShift?.id == shift.id {
            selectedOfferShift = nil
            weekValidationMessage = ""
        } else {
            selectedOfferShift = shift
            validateWeekCompatibility(selectedShift: shift, targetShift: targetShift)
        }
    }
    
    private func validateWeekCompatibility(selectedShift: Shift, targetShift: Shift) {
        if !ShiftTradeManager.areShiftsInSameWeek(selectedShift, targetShift) {
            weekValidationMessage = "⚠️ These shifts are not in the same week (Sunday-Saturday)"
        } else {
            weekValidationMessage = ""
        }
    }
    
    func loadUserShifts(for userId: String, targetShift: Shift) async {
        isLoading = true
        
        do {
            let result = try await shiftManager.getAllShifts(
                dateDescending: true,
                forLand: nil,
                location: nil,
                status: "available",
                specificDate: nil,
                startTime: nil,
                endTime: nil,
                minDurationTime: nil,
                maxDurationTime: nil,
                count: 50,
                lastDocument: nil
            )

            
            // Filter to show only current user's shifts
            let userOwnedShifts = result.items.filter { $0.userId == userId }
            
            // Get shifts available for trading with this specific target shift
            let availableShifts = try await shiftTradeManager.getAvailableShiftsForTradingWith(
                targetShift: targetShift,
                userShifts: userOwnedShifts,
                userId: userId
            )
            
            userShifts = userOwnedShifts
            availableUserShifts = availableShifts
            isLoading = false
            
        } catch {
            isLoading = false
            showError("Failed to load your shifts: \(error.localizedDescription)")
        }
    }
    
    func sendTradeRequest(tradedShift: Shift, fromUserId: String) async {
        guard let selectedShift = selectedOfferShift else {
            showError("Please select a shift to offer")
            return
        }
        
        // Final validation check
        if !ShiftTradeManager.areShiftsInSameWeek(selectedShift, tradedShift) {
            showError("Trades must be within the same week (Sunday–Saturday).")
            return
        }
        
        isLoading = true
        
        let tradeRequest = ShiftTrade(
            id: UUID().uuidString,
            shiftOffered: selectedShift.id,
            shiftRequested: tradedShift.id,
            fromUserId: fromUserId,
            toUserId: tradedShift.userId,
            status: "pending",
            createdAt: Date()
        )
        
        do {
            try await shiftTradeManager.createNewShiftTrade(
                shiftTrade: tradeRequest,
                offeredShift: selectedShift,
                requestedShift: tradedShift
            )
            
            isLoading = false
            showSuccess("Trade request sent successfully!")

            
            if let userReceivingNotification = try await UserManager.shared.getUser(uid: tradedShift.userId),
               let token = userReceivingNotification.fcmToken {
                
//                let location = selectedShift.location
//                let formatter = DateFormatter()
//                formatter.dateStyle = .medium
//                let date = formatter.string(from: selectedShift.date)
                
                let location = tradedShift.location
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                let date = formatter.string(from: tradedShift.date)
                
                sendNotification(
                    to: token,
                    message: "You have a new trade request for \(location) on \(date)",
                    title: "MouseTrade"
                )
            }
            
            
        } catch ShiftTradeValidationError.duplicatePairRequest {
            isLoading = false
            showError("There is already a pending trade request for this specific shift pairing.")
            
        } catch ShiftTradeValidationError.shiftsNotInSameWeek {
            isLoading = false
            showError("Trades must be within the same week (Sunday–Saturday).")
            
        } catch {
            isLoading = false
            showError("Failed to send trade request: \(error.localizedDescription)")
        }
    }
    
    private func showError(_ message: String) {
        alertTitle = "Error"
        alertMessage = message
        showingAlert = true
    }
    
    private func showSuccess(_ message: String) {
        alertTitle = "Success"
        alertMessage = message
        showingAlert = true
    }
    
    func resetState() {
        selectedOfferShift = nil
        userShifts = []
        availableUserShifts = []
        isLoading = false
        showingAlert = false
        alertMessage = ""
        alertTitle = ""
        weekValidationMessage = ""
    }
    
    
    func sendNotification(to token: String, message: String, title: String) {
        notificationManager.sendSingularPushNotification(token: token, message: message, title: title) { result in
            switch result {
            case .success(let success):
                if success {
                    print("Notification sent successfully")
                } else {
                    print("Failed to send notification")
                }
            case .failure(let error):
                print("Failed to send notification: \(error.localizedDescription)")
            }
        }
    }
    
    
    // Helper function to format week information for display
    func getWeekDisplayText(for shift: Shift) -> String {
        let boundaries = ShiftTradeManager.getWeekBoundaries(for: shift.date)
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "Week of \(formatter.string(from: boundaries.start))"
    }
}
