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
    
//    private func acceptTrade(_ trade: ShiftTrade) async {
//        guard let currentUserId = getCurrentUserId() else {
//            errorMessage = "User not authenticated"
//            return
//        }
//        
//        do {
//            // First, get both shifts to get user information
//            guard let offeredShift = try await shiftManager.getShift(id: trade.shiftOffered),
//                  let requestedShift = try await shiftManager.getShift(id: trade.shiftRequested) else {
//                errorMessage = "Could not find shift information"
//                return
//            }
//            
//            // Create AcceptedByUser objects for the shift transfers
//            let currentUserAcceptedBy = AcceptedByUser(
//                userId: currentUserId,
//                userName: requestedShift.userName, // We'll need to get this from profile or another source
//                hubId: requestedShift.hubId // We'll need to get this from profile or another source
//            )
//            
//            let otherUserAcceptedBy = AcceptedByUser(
//                userId: trade.fromUserId,
//                userName: offeredShift.userName,
//                hubId: offeredShift.hubId
//            )
//                        
//            // Update the trade status to accepted
//            try await updateTradeStatus(trade, status: "accepted")
//            
//            // Update both shifts - this is the key part:
//            // The shift that was offered (by fromUser) now gets accepted by the current user (toUser)
//            try await shiftManager.acceptShift(shiftId: trade.shiftOffered, acceptedBy: currentUserAcceptedBy, userWhoAcceptedTrade: currentUserAcceptedBy.userId)
//            
//            // The shift that was requested (by current user) now gets accepted by the fromUser
//            try await shiftManager.acceptShift(shiftId: trade.shiftRequested, acceptedBy: otherUserAcceptedBy, userWhoAcceptedTrade: "")
//            
//            let userReceivingNotification = try await UserManager.shared.getUser(uid: trade.fromUserId)
//            if let token = userReceivingNotification?.fcmToken {
//                sendNotification(to: token, message: "Your shift at \(offeredShift.land.replacingOccurrences(of: "_", with: " ")), \(offeredShift.location) has been ACCEPTED!", title: "MouseTrade")
//            }
//            
//            await loadTradeRequests() // Refresh the list
//            
//            confirmationAlert()
//            
//        } catch {
//            errorMessage = "Failed to accept trade: \(error.localizedDescription)"
//        }
//    }
//    
//    private func declineTrade(_ trade: ShiftTrade, offeredShiftId: String) async {
//        do {
//            try await updateTradeStatus(trade, status: "declined")
//            
//            let offeredShift = try await ShiftManager.shared.getShift(id: offeredShiftId)
//            let userReceivingNotification = try await UserManager.shared.getUser(uid: trade.fromUserId)
//            if let token = userReceivingNotification?.fcmToken {
//                sendNotification(to: token, message: "Your shift at \(String(describing: offeredShift?.land.replacingOccurrences(of: "_", with: " "))), \(String(describing: offeredShift?.location)) has been DECLINED!", title: "MouseTrade")
//            }
//            
//            await loadTradeRequests() // Refresh the list
//        } catch {
//            errorMessage = "Failed to decline trade: \(error.localizedDescription)"
//        }
//    }
    
    private func acceptTrade(_ trade: ShiftTrade) async {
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
            
            // Update both shifts
            
//            try await shiftManager.acceptShift(
//                shiftId: trade.shiftOffered,
//                acceptedBy: currentUserAcceptedBy,
//                userWhoAcceptedTrade: currentUserAcceptedBy.userId
//            )
//            
//            try await shiftManager.acceptShift(
//                shiftId: trade.shiftRequested,
//                acceptedBy: otherUserAcceptedBy,
//                userWhoAcceptedTrade: otherUserAcceptedBy.userId
//            )
            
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

    private func declineTrade(_ trade: ShiftTrade) async {
        do {
            try await updateTradeStatus(trade, status: "declined")
            
            if let offeredShift = try await ShiftManager.shared.getShift(id: trade.shiftOffered),
               let requestedShift = try await shiftManager.getShift(id: trade.shiftRequested),
               let userReceivingNotification = try await UserManager.shared.getUser(uid: trade.fromUserId),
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



struct TradeView: View {
    @StateObject var viewModel = TradeViewModel()
    @EnvironmentObject var profileModel: ProfileModel
    
    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isLoading {
                Spacer()
                ProgressView("Loading trade requests...")
                Spacer()
            } else if let errorMessage = viewModel.errorMessage {
                Spacer()
                Text(errorMessage)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding()
                Spacer()
            } else if viewModel.incomingTradeRequests.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "arrow.up.arrow.down.circle")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No trade requests")
                        .font(.title2)
                        .foregroundColor(.gray)
                    Text("Trade requests will appear here")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                List {
                    Section(header: Text("Incoming Requests")) {
                        ForEach(viewModel.incomingTradeRequests, id: \.id) { trade in
                            IncomingTradeRequestRow(trade: trade)
                                .swipeActions(edge: .leading) {
                                    Button {
                                        viewModel.showAcceptTradeAlert(for: trade)
                                    } label: {
                                        Label("Accept", systemImage: "checkmark")
                                    }
                                    .tint(.green)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button {
                                        viewModel.showDeclineTradeAlert(for: trade)
                                    } label: {
                                        Label("Decline", systemImage: "xmark")
                                    }
                                    .tint(.red)
                                }
                        }
                        .listRowBackground(Color.white.opacity(0.1))
                    }
                }
                .listStyle(.insetGrouped)               // Rounded grouped style
                .scrollContentBackground(.hidden)       // Hide default gray background
                .background(Color.clear)                // Let .backgroundColour() show
            }
        }
        .refreshable {
            viewModel.refreshData()
        }
        .backgroundColour()
        .navigationTitle("Trade Requests")
        .alert(viewModel.alertTitle, isPresented: $viewModel.showingAlert) {
            Button("Cancel", role: .cancel) {
                viewModel.pendingTradeAction = nil
            }
            Button("Confirm") {
                viewModel.pendingTradeAction?()
                viewModel.pendingTradeAction = nil
            }
        } message: {
            Text(viewModel.alertMessage)
        }
    }
}


struct IncomingTradeRequestRow: View {
    @State var shiftWanted: Shift?
    @State var shiftOffered: Shift?
    
    @State private var isLoading = false
    @State private var showShiftDetailView = false
    
    let trade: ShiftTrade
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !isLoading {
                HStack(alignment: .top) {
                    Group {
                        Text("Request from: ") + Text("\(shiftOffered?.userName.split(separator: " ").first.map(String.init) ?? "Unknown")").bold()
                    }
                    .lineLimit(1)
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Pending")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                        
                        Text(formatDate(trade.createdAt))
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                HStack {
                    Text("⬅ Swipe to respond")
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .opacity(0.7)
                    
                    Spacer()
                    
                    Button {
                        showShiftDetailView = true
                    } label: {
                        Text("View details")
                    }
                }
            } else {
                ProgressView("Loading Shift Trade Details...")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.vertical, 4)
        .onAppear {
            Task {
                isLoading = true
                self.shiftWanted = try await getShiftDetails(trade.shiftRequested)
                self.shiftOffered = try await getShiftDetails(trade.shiftOffered)
                isLoading = false
            }
        }
        .sheet(isPresented: $showShiftDetailView) {
            NavigationStack {
                ShiftTradeDetailsView(shiftWanted: shiftWanted!, shiftOffered: shiftOffered!)
            }
        }
    }
    
    func getShiftDetails(_ shiftId: String) async throws -> Shift? {
        try await ShiftManager.shared.getShift(id: shiftId)
    }
    
    private func formatShiftId(_ shiftId: String) -> String {
        return "Shift \(String(shiftId.prefix(8)))"
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}



struct StatusBadge: View {
    let status: String
    
    var body: some View {
        Text(status.capitalized)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(4)
    }
    
    private var backgroundColor: Color {
        switch status.lowercased() {
        case "pending":
            return Color.orange.opacity(0.2)
        case "accepted":
            return Color.green.opacity(0.2)
        case "declined":
            return Color.red.opacity(0.2)
        default:
            return Color.gray.opacity(0.2)
        }
    }
    
    private var foregroundColor: Color {
        switch status.lowercased() {
        case "pending":
            return .orange
        case "accepted":
            return .green
        case "declined":
            return .red
        default:
            return .gray
        }
    }
}
