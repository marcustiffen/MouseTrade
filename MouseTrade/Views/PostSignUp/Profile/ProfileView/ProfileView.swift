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
                
                Section("Contact us") {
                    Link("Support", destination: URL(string: "https://www.mousetrade.app/support")!)
                        .listRowBackground(Color.white.opacity(0.1))
                    
                    Link("Give us feedback", destination: URL(string: "https://www.mousetrade.app/feedback")!)
                        .listRowBackground(Color.white.opacity(0.1))
                    
                    Link("Privacy policy", destination: URL(string: "https://www.mousetrade.app/privacy-policy")!)
                        .listRowBackground(Color.white.opacity(0.1))
                }
                
                Section {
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
