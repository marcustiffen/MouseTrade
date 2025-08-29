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

struct ShiftTradeView: View {
    @ObservedObject var searchViewModel: SearchViewModel
    let tradedShift: Shift
    @EnvironmentObject var profileModel: ProfileModel
    @Environment(\.presentationMode) var presentationMode
    
    @StateObject private var tradeViewModel = ShiftTradeViewModel()
    
    var body: some View {
        VStack {
            if tradeViewModel.isLoading {
                Spacer()
                ProgressView("Loading your shifts...")
                Spacer()
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    // Shift being requested
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Shift you want:")
                                .font(.headline)
                            Spacer()
                            Text(tradeViewModel.getWeekDisplayText(for: tradedShift))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        ShiftRowView(shift: tradedShift, showHubIdButton: false, isEditMode: .constant(false))
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                    }
                    
                    Divider()
                    
                    // User's shifts to offer
                    VStack(spacing: 8) {
                        HStack {
                            Text("Your shifts to offer:")
                                .font(.headline)
                            Spacer()
                            Text("(Must be same week)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        if !tradeViewModel.hasAvailableShifts {
                            VStack(spacing: 12) {
                                Image(systemName: "calendar.badge.exclamationmark")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                
                                VStack(spacing: 8) {
                                    Text("No compatible shifts found")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    
                                    Group {
                                        Text("Your shifts must be:")
                                        Text("• In the same week (Sunday-Saturday)")
                                        Text("• Not already in a trade request with this shift")
                                        Text("• Available for trading")
                                    }
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                }
                                .multilineTextAlignment(.leading)
                            }
                            .padding()
                        } else {
                            List {
                                ForEach(tradeViewModel.availableUserShifts, id: \.id) { shift in
                                    Button(action: {
                                        tradeViewModel.toggleShiftSelection(shift, targetShift: tradedShift)
                                    }) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            HStack {
                                                ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
                                                Spacer()
                                                if tradeViewModel.selectedOfferShift?.id == shift.id {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .foregroundColor(.blue)
                                                }
                                            }
                                            
                                            // Week display
                                            HStack {
                                                Text(tradeViewModel.getWeekDisplayText(for: shift))
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                Spacer()
                                                
                                                // Week compatibility indicator
                                                if ShiftTradeManager.areShiftsInSameWeek(shift, tradedShift) {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .foregroundColor(.green)
                                                        .font(.caption)
                                                } else {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .foregroundColor(.red)
                                                        .font(.caption)
                                                }
                                            }
                                        }
                                        .padding(.horizontal, -20)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .listStyle(PlainListStyle())
                        }
                    }
                    
                    // Week validation warning
                    if !tradeViewModel.weekValidationMessage.isEmpty {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(tradeViewModel.weekValidationMessage)
                                .font(.caption)
                                .foregroundColor(.orange)
                            Spacer()
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    Spacer()
                    
                    // Action buttons
                    VStack(spacing: 12) {
                        Button("Send Trade Request") {
                            sendTradeRequest()
                        }
                        .disabled(!tradeViewModel.isTradeRequestValid)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(tradeViewModel.isTradeRequestValid ? Color.blue : Color.gray)
                        .cornerRadius(10)
                        
                        Button("Cancel") {
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.red)
                    }
                    .padding()
                }
                .padding()
            }
        }
        .navigationTitle("Trade Request")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadUserShifts()
            
            // Load pending pairs when view appears
            Task {
                try? await ShiftTradeManager.shared.loadPendingPairs()
            }
        }
        .onDisappear {
            tradeViewModel.resetState()
        }
        .alert(isPresented: $tradeViewModel.showingAlert) {
            Alert(
                title: Text(tradeViewModel.alertTitle),
                message: Text(tradeViewModel.alertMessage),
                dismissButton: .default(Text("OK")) {
                    if tradeViewModel.alertTitle == "Success" {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            )
        }
    }
    
    private func loadUserShifts() {
        let userId = profileModel.user?.uid ?? ""
        
        Task {
            await tradeViewModel.loadUserShifts(for: userId, targetShift: tradedShift)
        }
    }
    
    private func sendTradeRequest() {
        let userId = profileModel.user?.uid ?? ""
        
        Task {
            await tradeViewModel.sendTradeRequest(
                tradedShift: tradedShift,
                fromUserId: userId
            )
            print("Current User FCM Token: \(profileModel.user?.fcmToken ?? "no token")")
        }
    }
}
