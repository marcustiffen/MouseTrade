import SwiftUI



struct ShiftTradeDetailsView: View {
    
    let shiftWanted: Shift
    let shiftOffered: Shift
    
    @EnvironmentObject var profileModel: ProfileModel
    @Environment(\.presentationMode) var presentationMode
        
    var body: some View {
//        VStack {
//            VStack(alignment: .leading, spacing: 16) {
//                // Shift being requested
//                VStack(alignment: .leading, spacing: 8) {
//                    Text("Shift they want:")
//                        .font(.headline)
//                    ShiftRowView(shift: shiftWanted, showHubIdButton: false, isEditMode: .constant(false))
//                        .cornerRadius(8)
//                }
//                
//                Divider()
//                
//                VStack(alignment: .leading, spacing: 8) {
//                    Text("Shift they offered:")
//                        .font(.headline)
//                    ShiftRowView(shift: shiftOffered, showHubIdButton: false, isEditMode: .constant(false))
//                        .cornerRadius(8)
//                }
//                
//                Spacer()
//                
//            }
//        }
        List {
            Section("Shift they want") {
                ShiftRowView(shift: shiftWanted, showHubIdButton: false, isEditMode: .constant(false))
            }
            
//            Divider()
            
            Section("Shift they offered") {
                ShiftRowView(shift: shiftOffered, showHubIdButton: false, isEditMode: .constant(false))
            }
        }
        .navigationTitle("Trade Request Info")
        .navigationBarTitleDisplayMode(.inline)
    }
}
