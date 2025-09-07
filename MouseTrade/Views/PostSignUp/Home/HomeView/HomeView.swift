import SwiftUI
import FirebaseFirestore
import Combine



struct HomeView: View {
    
    @StateObject private var viewModel = HomeViewModel()
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var showMyShifts = true
    @State private var isEditMode: Bool = false
    @State private var showCreateShiftSheet: Bool = false
    @State private var selectedShift: Shift? = nil

    
    var body: some View {
        VStack {
            List {
//                Button("Create Shift") {
//                    showCreateShiftSheet.toggle()
//                }
                
                Section(
                    header: SectionHeaderView(
                        title: "My Shifts",
                        toggleState: $showMyShifts
                    )
                ) {
                    if showMyShifts {
                        ForEach(viewModel.shifts.filter({
                            $0.acceptedBy?.userId == profileModel.user?.uid ||
                            $0.userId == profileModel.user?.uid
                        }), id: \.id) { shift in
                            ShiftRowView(shift: shift, showHubIdButton: false, isEditMode: $isEditMode)
                                .listRowBackground(Color.white.opacity(0.1))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden) // hide default List background
            .background(Color.mouseTradeBlue) // your custom background
            .listStyle(.insetGrouped)
        }
        .onAppear {
            viewModel.addListenerForMyShifts(for: profileModel.user?.uid ?? "")
        }
        .backgroundColour()
        .navigationTitle("Home")
    }
    
    func showHubIdButton(_ shift: Shift) -> Bool {
        return shift.userWhoAcceptedTrade == profileModel.user?.uid
    }
}
