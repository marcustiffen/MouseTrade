import SwiftUI

struct SplashView: View {
    @State private var isAuthenticated: Bool = false
    @StateObject var profileModel = ProfileModel()
    
    @State private var loadingUser: Bool = false
    
    
    var body: some View {
        ZStack {
            if !loadingUser {
                    ContentView(isAuthenticated: $isAuthenticated)
                        .environmentObject(profileModel)
            } else {
                ProgressView("Loading user")
            }
        }
        .onAppear {
            Task {
                await checkUser()
            }
        }
    }
    
    func checkUser() async {
        loadingUser = true
        let loadedUser = await profileModel.loadCurrentUser()
        print(loadedUser?.uid ?? "No user logged in")
        if loadedUser != nil {
            self.isAuthenticated = true
        } else {
            self.isAuthenticated = false
        }
        loadingUser = false
    }
    
}
