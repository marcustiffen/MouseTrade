import SwiftUI
import Network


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
//        .onAppear {
//            Task {
//                await checkUser()
//            }
//        }
    }
    
//    func checkUser() async {
//        let loadedUser = await profileModel.loadCurrentUser()
//        print(loadedUser?.uid ?? "No user logged in")
//        if loadedUser != nil {
//            self.isAuthenticated = true
//        } else {
//            self.isAuthenticated = false
//        }
//    }
}




class NetworkManager: ObservableObject {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")

    @Published var isDisconnected: Bool = false

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isDisconnected = (path.status != .satisfied)

                if path.status == .satisfied {} else {}

                if path.usesInterfaceType(.wifi) {} else if path.usesInterfaceType(.cellular) {}
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
