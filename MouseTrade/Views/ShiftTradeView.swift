import SwiftUI

@MainActor
class ShiftTradeViewModel: ObservableObject {
    
    @Published var selectedOfferShift: Shift?
    @Published var userShifts: [Shift] = []
    @Published var isLoading = false
    @Published var showingAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    private let shiftTradeManager = ShiftTradeManager.shared
    private let shiftManager = ShiftManager.shared
    
    var isTradeRequestValid: Bool {
        selectedOfferShift != nil && !isLoading
    }
    
    var hasAvailableShifts: Bool {
        !userShifts.isEmpty
    }
    
    func toggleShiftSelection(_ shift: Shift) {
        if selectedOfferShift?.id == shift.id {
            selectedOfferShift = nil
        } else {
            selectedOfferShift = shift
        }
    }
    
    func loadUserShifts(for userId: String) async {
        isLoading = true
        
        do {
            let result = try await shiftManager.getAllShifts(
                dateDescending: true,
                forLand: nil,
                location: nil,
                status: "available",
                count: 50,
                lastDocument: nil
            )
            
            // Filter to show only current user's shifts
            let userOwnedShifts = result.shifts.filter { $0.userId == userId }
            
            // Filter out shifts that are already involved in pending/accepted trades
            let availableShifts = try await shiftTradeManager.getAvailableShiftsForTrading(
                userShifts: userOwnedShifts,
                userId: userId
            )
            
            userShifts = availableShifts
            isLoading = false
            
        } catch {
            isLoading = false
            showError("Failed to load your shifts: \(error.localizedDescription)")
        }
    }
    
    func sendTradeRequest(
        tradedShift: Shift,
        fromUserId: String,
        onSuccess: @escaping () -> Void
    ) async {
        guard let selectedShift = selectedOfferShift else {
            showError("Please select a shift to offer")
            return
        }
        
        isLoading = true
        
        let tradeRequest = ShiftTrade(
            shiftOffered: selectedShift.id,
            shiftRequested: tradedShift.id,
            fromUserId: fromUserId,
            toUserId: tradedShift.userId,
            status: "pending",
//            userWhoAcceptedTrade: nil,
            createdAt: Date()
        )
        
        do {
            try await shiftTradeManager.createNewShiftTrade(shiftTrade: tradeRequest)
            
            isLoading = false
            showSuccess("Trade request sent successfully!")
            onSuccess()
            
        } catch ShiftTradeError.duplicateTradeRequest {
            isLoading = false
            showError("You have already sent a trade request for these shifts.")
            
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
        isLoading = false
        showingAlert = false
        alertMessage = ""
        alertTitle = ""
    }
    
    // Helper method to create shift trade (original method you had)
//    func createShiftTrade(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String, status: String) async throws {
//        let newShiftTrade = ShiftTrade(
//            shiftOffered: shiftOffered,
//            shiftRequested: shiftRequested,
//            fromUserId: fromUserId,
//            toUserId: toUserId,
//            status: status,
//            createdAt: Date()
//        )
//        try await ShiftTradeManager.shared.createNewShiftTrade(shiftTrade: newShiftTrade)
//    }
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
                        Text("Shift you want:")
                            .font(.headline)
                        ShiftRowView(shift: tradedShift, showHubIdButton: false, isEditMode: .constant(false))
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                    }
                    
                    Divider()
                    
                    // User's shifts to offer
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your shifts to offer:")
                            .font(.headline)
                        
                        if !tradeViewModel.hasAvailableShifts {
                            VStack(spacing: 8) {
                                Text("No shifts available for trading")
                                    .foregroundColor(.gray)
                                    .font(.subheadline)
                                Text("You may not have any shifts, or all your shifts are already involved in pending trade requests.")
                                    .foregroundColor(.gray)
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                        } else {
                            List {
                                ForEach(tradeViewModel.userShifts, id: \.id) { shift in
                                    Button(action: {
                                        tradeViewModel.toggleShiftSelection(shift)
                                    }) {
                                        HStack {
                                            ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
                                            Spacer()
                                            if tradeViewModel.selectedOfferShift?.id == shift.id {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundColor(.blue)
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
            await tradeViewModel.loadUserShifts(for: userId)
        }
    }
    
    private func sendTradeRequest() {
        let userId = profileModel.user?.uid ?? ""
        
        Task {
            await tradeViewModel.sendTradeRequest(
                tradedShift: tradedShift,
                fromUserId: userId,
                onSuccess: {
                    // Any additional success handling can go here
                }
            )
        }
    }
}
