import Foundation
import SwiftUI
import FirebaseAuth



@MainActor
class TradeViewModel: ObservableObject {
    @Published var incomingTradeRequests: [ShiftTrade] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Alert properties
    @Published var showingAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var pendingTradeAction: (() -> Void)?
    
    private let shiftTradeManager = ShiftTradeManager.shared
    private let shiftManager = ShiftManager.shared
    private let notificationManager = NotificationManager.shared

    
    init() {
        Task {
            await loadTradeRequests()
        }
    }
    
    func loadTradeRequests() async {
        guard let currentUserId = getCurrentUserId() else {
            errorMessage = "User not authenticated"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let allTrades = try await shiftTradeManager.getTradeRequestsForUser(userId: currentUserId)
            
            // Separate incoming and outgoing requests
            incomingTradeRequests = allTrades.filter { $0.toUserId == currentUserId && $0.status == "pending" }
            
        } catch {
            errorMessage = "Failed to load trade requests: \(error.localizedDescription)"
            isLoading = false
        }
        
        isLoading = false
    }
    
    func refreshData() {
        Task {
            await loadTradeRequests()
        }
    }
    
    
    func showAcceptTradeAlert(for trade: ShiftTrade) {
        alertTitle = "Accept Trade Request"
        alertMessage = "Are you sure you want to accept this trade request? This action cannot be undone."
        pendingTradeAction = {
            Task {
                await self.acceptTrade(trade)
            }
        }
        showingAlert = true
    }
    
    func showDeclineTradeAlert(for trade: ShiftTrade) {
    
        alertTitle = "Decline Trade Request"
        alertMessage = "Are you sure you want to decline this trade request?"
        pendingTradeAction = {
            Task {
                await self.declineTrade(trade)
            }
        }
        showingAlert = true
    }
    
    
    func acceptTrade(_ trade: ShiftTrade) async {
        guard let currentUserId = getCurrentUserId() else {
            errorMessage = "User not authenticated"
            return
        }
        
        do {
            // Get both shifts
            guard let offeredShift = try await shiftManager.getShift(id: trade.shiftOffered),
                  let requestedShift = try await shiftManager.getShift(id: trade.shiftRequested) else {
                errorMessage = "Could not find shift information"
                return
            }
            
            // Create AcceptedByUser objects
            let currentUserAcceptedBy = AcceptedByUser(
                userId: currentUserId,
                userName: requestedShift.userName,
                hubId: requestedShift.hubId
            )
            
            let otherUserAcceptedBy = AcceptedByUser(
                userId: trade.fromUserId,
                userName: offeredShift.userName,
                hubId: offeredShift.hubId
            )
                        
            // Update trade status
            try await updateTradeStatus(trade, status: "accepted")
            
            try await shiftManager.acceptShift(
                shiftId: trade.shiftOffered,
                acceptedBy: currentUserAcceptedBy,
                userWhoAcceptedTrade: currentUserAcceptedBy.userId  // Person B (who pressed accept)
            )

            try await shiftManager.acceptShift(
                shiftId: trade.shiftRequested,
                acceptedBy: otherUserAcceptedBy,
                userWhoAcceptedTrade: currentUserAcceptedBy.userId  // CHANGED: Also Person B (who pressed accept)
            )
            
            // Notify the other user
            if let userReceivingNotification = try await UserManager.shared.getUser(uid: trade.fromUserId),
               let token = userReceivingNotification.fcmToken {
                
//                let location = offeredShift.location
//                let formatter = DateFormatter()
//                formatter.dateStyle = .medium
//                let date = formatter.string(from: offeredShift.date)
                
                let location = requestedShift.location
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                let date = formatter.string(from: requestedShift.date)
                
                sendNotification(
                    to: token,
                    message: "✅ Your shift trade request for \(location) on \(date) has been ACCEPTED",
                    title: "MouseTrade"
                )
            }
            
            await loadTradeRequests()
            confirmationAlert()
            
        } catch {
            errorMessage = "Failed to accept trade: \(error.localizedDescription)"
        }
    }

    func declineTrade(_ trade: ShiftTrade) async {
        do {
            try await updateTradeStatus(trade, status: "declined")
            
            if let requestedShift = try await shiftManager.getShift(id: trade.shiftRequested),
               let userReceivingNotification = try await UserManager.shared.getUser(uid: trade.fromUserId),
               let token = userReceivingNotification.fcmToken {
                
                let location = requestedShift.location
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                let date = formatter.string(from: requestedShift.date)
                
                sendNotification(
                    to: token,
                    message: "❌ Your shift trade request for \(location) on \(date) has been DECLINED",
                    title: "MouseTrade"
                )
            }
            
            await loadTradeRequests()
        } catch {
            errorMessage = "Failed to decline trade: \(error.localizedDescription)"
        }
    }

    
    private func updateTradeStatus(_ trade: ShiftTrade, status: String) async throws {
        var updatedTrade = trade
        updatedTrade.status = status
        
        try await shiftTradeManager.updateShiftTrade(updatedTrade)
    }
    
    private func getCurrentUserId() -> String? {
        Auth.auth().currentUser?.uid
    }
    
    
    func confirmationAlert() {
        alertTitle = "Shift trade confirmed"
        alertMessage = "View the users HubId in MyShifts"
        showingAlert = true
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
}
