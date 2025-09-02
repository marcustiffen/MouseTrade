import SwiftUI



struct ShiftTradeDetailsView: View {
    
    let shiftTrade: ShiftTrade
    let shiftWanted: Shift
    let shiftOffered: Shift
    
    @EnvironmentObject var profileModel: ProfileModel
    @ObservedObject var tradeViewModel: TradeViewModel
    @Environment(\.presentationMode) var presentationMode

    
    @State private var showAlert: Bool = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    
    @State private var action: (() -> Void)? = nil
    
        
    var body: some View {
        VStack {
            List {
                Section("Shift they want") {
                    ShiftRowView(shift: shiftWanted, showHubIdButton: false, isEditMode: .constant(false))
                }
                
                
                Section("Shift they offered") {
                    ShiftRowView(shift: shiftOffered, showHubIdButton: false, isEditMode: .constant(false))
                }
            }
            
            Spacer()
            
            HStack {
                Button {
//                    Task {
//                        await tradeViewModel.acceptTrade(shiftTrade)
//                        presentationMode.wrappedValue.dismiss()
//                    }
                    alertTitle = "Accept Trade"
                    alertMessage = "Are you sure you want to accept this trade?"
                    showAlert = true
                    self.action = {
                        Task {
                            await tradeViewModel.acceptTrade(shiftTrade)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                } label: {
                    Text("Accept")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.blue))
                }
                
                Spacer()
                
                Button {
//                    Task {
//                        await tradeViewModel.declineTrade(shiftTrade)
//                        presentationMode.wrappedValue.dismiss()
//                    }
                    alertTitle = "Decline Trade"
                    alertMessage = "Are you sure you want to decline this trade?"
                    showAlert = true
                    self.action = {
                        Task {
                            await tradeViewModel.declineTrade(shiftTrade)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                } label: {
                    Text("Decline")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.red))
                }
            }
            .padding([.horizontal, .bottom], 30)
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Confirm") {
                action?()
                action = nil
            }
        } message: {
            Text(alertMessage)
        }
        .navigationTitle("Trade Request Info")
        .navigationBarTitleDisplayMode(.inline)
    }
}
