import SwiftUI


struct ProfileView: View {
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var profileModel: ProfileModel
    @EnvironmentObject var landManager: LandManager
    
    @State private var navigateToDeleteUser = false
    
    var body: some View {
        VStack {
            List {
                Section("Shift Info") {
                    NavigationLink("Edit Profile") {
                        EditProfileView(editingName: profileModel.user?.name ?? "", editingHubId: profileModel.user?.hubId ?? "")
                            .environmentObject(profileModel)
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                    
                    NavigationLink("My Shifts") {
                        MyShiftsView()
                            .environmentObject(profileModel)
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                }
                
                Section("General Info") {
                    Link("Contact us", destination: URL(string: "https://www.mousetrade.app/support")!)
                        .listRowBackground(Color.white.opacity(0.1))
                    
                    Button("Sign out") {
                        Task {
                            try profileModel.signOut()
                            isAuthenticated = false
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                    
                    Button("Delete account", role: .destructive) {
                        navigateToDeleteUser = true
                    }
                    .listRowBackground(Color.white.opacity(0.1))
                }
            }
            .scrollContentBackground(.hidden) // hide default List background
            .background(Color.mouseTradeBlue) // your custom background
            .listStyle(.insetGrouped)
        }
        .backgroundColour()
        .navigationTitle("Profile")
        .navigationDestination(isPresented: $navigateToDeleteUser) {
            DeleteUserView(isAuthenticated: $isAuthenticated)
        }
    }
}
