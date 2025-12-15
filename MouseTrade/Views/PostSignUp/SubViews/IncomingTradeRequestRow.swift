import SwiftUI


struct IncomingTradeRequestRow: View {
    @State var shiftWanted: Shift?
    @State var shiftOffered: Shift?
    
    @State private var isLoading = false
    @State private var showShiftDetailView = false
    
    @ObservedObject var viewModel: TradeViewModel
    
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
                ShiftTradeDetailsView(shiftTrade: trade, shiftWanted: shiftWanted!, shiftOffered: shiftOffered!, tradeViewModel: viewModel)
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
