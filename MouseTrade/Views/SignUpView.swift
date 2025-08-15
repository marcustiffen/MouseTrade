import SwiftUI
import FirebaseFirestore


@MainActor
class SignUpViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var firstName: String = ""
    @Published var lastName: String = ""
    @Published var selectedLand: Land?
    @Published var hubId: String = ""
    
//    @Published var lands: [Land] = []
    
    @Published var showAlert: Bool = false
    @Published var alertMessage: String = ""
    @Published var alertTitle: String = ""
    
    private let db = Firestore.firestore()
    
    
//    init() {
//        Task {
//            await loadLands()
//        }
//    }
    
    
//    func loadLands() async {
//        self.lands = await LandManager.shared.loadLands()
//    }

    
    func createAccount() async throws {
        guard !email.isEmpty, !password.isEmpty else {
            print("No email or password found.")
            return
        }
        
        let authDataResult = try await AuthenticationManager.shared.createUser(email: email, password: password, name: firstName + " " + lastName)
        let user = DBUser(auth: authDataResult, selectedLand: selectedLand, hubId: hubId)
        try await UserManager.shared.createNewUser(user: user)
    }
}



struct SignUpView: View {
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var landManager: LandManager
    @EnvironmentObject var profileModel: ProfileModel
    
    @StateObject var viewModel = SignUpViewModel()
        
    @State private var showAlert = false
    @State private var isLoading = false
    
    var body: some View {
        VStack {
            Text("Sign Up View")
            
            
            TextField("First Name", text: $viewModel.firstName)
            
            TextField("Last Name", text: $viewModel.lastName)
            
            TextField("Email", text: $viewModel.email)
            
            TextField("Password", text: $viewModel.password)
            
            TextField("Hub ID", text: $viewModel.hubId)
            
            Picker("Select your Land", selection: $viewModel.selectedLand) {
                Text("Select a Land").tag(nil as Land?) // <-- this allows nil to be valid
                
                ForEach(landManager.lands, id: \.id) { land in
                    Text(land.id.replacingOccurrences(of: "_", with: " ")).tag(Optional(land))
                }
            }
            .pickerStyle(.menu)
            
            if !isLoading {
                Button {
                    isLoading = true
                    Task {
                        do {
                            try await viewModel.createAccount()
                            let loadedUser = await profileModel.loadCurrentUser()
                            if loadedUser != nil {
                                self.isAuthenticated = true
                            } else {
                                self.isAuthenticated = false
                            }
//                            isAuthenticated = true
                        } catch {
                            print(error)
                            
                        }
                    }
                    isLoading = false
                } label: {
                    Text("Sign Up")
                }
                .disabled(viewModel.selectedLand == nil)
            } else {
                ProgressView("Creating account...")
            }
        }
    }
}
