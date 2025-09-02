import SwiftUI
import FirebaseFirestore
import Combine


@MainActor
class HomeViewModel: ObservableObject {
    @Published var shifts: [Shift] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    
    private let shiftManager = ShiftManager.shared
    
    private var cancellables = Set<AnyCancellable>()
    
    
    func addListenerForMyShifts(for currentUserId: String) {
        shiftManager.getMyShiftsListener(currentUserId: currentUserId)
            .sink { completion in
                // Handle error if needed
            } receiveValue: { [weak self] shifts in
                self?.shifts = shifts
            }
            .store(in: &cancellables)
    }
    
    
    func deleteShift(_ shift: Shift) async throws {
        try await shiftManager.deleteShift(id: shift.id)
    }
    
}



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
//                                .onTapGesture {
//                                    if isEditMode == true {
//                                        selectedShift = shift
//                                    }
//                                }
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
//        .sheet(item: $selectedShift) { shift in
//            NavigationStack {
//                EditTradeView(viewModel: viewModel, editingShift: shift)
//                    .environmentObject(profileModel)
//            }
//        }
//        .toolbar {
//            ToolbarItem(placement: .topBarTrailing) {
//                Button {
//                    isEditMode.toggle()
//                } label: {
//                    Text(isEditMode == false ? "Edit" : "Done")
//                }
//            }
//        }
    }
    
    func showHubIdButton(_ shift: Shift) -> Bool {
        return shift.userWhoAcceptedTrade == profileModel.user?.uid
    }
}





