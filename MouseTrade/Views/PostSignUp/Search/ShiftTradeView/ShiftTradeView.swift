import SwiftUI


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
                                        .padding(.horizontal, -10)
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
