import SwiftUI


struct ShiftRowWithTradeInfo: View {
    let shift: Shift
    let searchViewModel: SearchViewModel
    let currentUserId: String
    
    private var canTrade: Bool {
        searchViewModel.hasValidTradeOptions(for: shift, userId: currentUserId)
    }
    
    private var userShiftsForTrade: [Shift] {
        searchViewModel.getUserShiftsForTrade(with: shift)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: .constant(false))
            
            // Week and trade info
            HStack {
                Text("⬅️ Swipe to trade")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                // Week information
                HStack {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(shift.date.weekRangeString)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
            }
        }
    }
}
