import SwiftUI


struct ContentView: View {
    
    @Binding var isAuthenticated: Bool
    @EnvironmentObject var profileModel: ProfileModel
    
    @StateObject var networkManager = NetworkManager()
    
    var body: some View {
        ZStack {
            if isAuthenticated {
                TabbarView(isAuthenticated: $isAuthenticated)
                    .environmentObject(profileModel)
            } else {
                NavigationStack {
                    SignInView(isAuthenticated: $isAuthenticated)
                        .environmentObject(profileModel)
                }
            }
        }
        .fullScreenCover(isPresented: $networkManager.isDisconnected) {
            VStack {
                Text("🚫 No Internet Connection")
                    .font(.title)
                    .padding()
            }
        }
    }
}
