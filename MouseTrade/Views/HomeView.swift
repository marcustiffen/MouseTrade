import SwiftUI
import FirebaseFirestore


@MainActor
class HomeViewModel: ObservableObject {
    
    @Published var shifts: [Shift] = []
    private var lastDocument: DocumentSnapshot? = nil
    
//    func loadShifts(land: Land) {
//        Task {
//            let (newShifts, lastDocument) = try await ShiftManager.shared.getAllShifts(dateDescending: nil, forLand: land.id, location: nil, status: "available", count: 5, lastDocument: lastDocument)
//            
//            self.shifts.append(contentsOf: newShifts)
//            if let lastDocument {
//                self.lastDocument = lastDocument
//            }
//        }
//    }
    
}



struct HomeView: View {
    
    @State private var showCreateShiftSheet: Bool = false
    
    @StateObject private var viewModel = HomeViewModel()
    
    @EnvironmentObject var profileModel: ProfileModel
    
    var body: some View {
        VStack {
            
//            ForEach(viewModel.shifts, id: \.id) { shift in
//                Text(shift.land)
//            }
            
        }
        .backgroundColour()
        .navigationTitle("Home")
        .onAppear {
//            guard let land = profileModel.user?.selectedLand else { return }
//            viewModel.loadShifts(land: land)
        }
        .sheet(isPresented: $showCreateShiftSheet, content: {
            NavigationStack {
                CreateShiftView(showCreateTradeSheet: $showCreateShiftSheet)
                    .environmentObject(profileModel)
            }
        })
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showCreateShiftSheet.toggle()
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(.white)
                }
            }
        }
    }
}
