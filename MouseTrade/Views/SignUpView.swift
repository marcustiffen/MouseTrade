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
    
    func createAccount() async throws {
        guard !email.isEmpty, !password.isEmpty else {
            print("No email or password found.")
            return
        }
        
        let authDataResult = try await AuthenticationManager.shared.createUser(email: email, password: password, name: firstName + " " + lastName)
        let user = DBUser(auth: authDataResult, selectedLand: selectedLand, hubId: hubId)
        try await UserManager.shared.createNewUser(user: user)
    }
    
    
    @discardableResult
    func checkSignUp() -> Bool {
        // First + Last Name
        guard !firstName.trimmingCharacters(in: .whitespaces).isEmpty else {
            showError(title: "Missing First name", message: "Please enter your first name.")
            return false
        }
        guard !lastName.trimmingCharacters(in: .whitespaces).isEmpty else {
            showError(title: "Missing Last name", message: "Please enter your last name.")
            return false
        }
        
        // Email
        guard !email.isEmpty else {
            showError(title: "Missing Email", message: "Please enter your email.")
            return false
        }
        guard isValidEmail(email) else {
            showError(title: "Invalid Email", message: "Please enter a valid email address.")
            return false
        }
        
        // Password
        guard !password.isEmpty else {
            showError(title: "Missing Password", message: "Please enter a password.")
            return false
        }
        
        // Hub ID
        guard !hubId.trimmingCharacters(in: .whitespaces).isEmpty else {
            showError(title: "Missing Hub ID", message: "Please enter your Hub ID.")
            return false
        }
        
        // Land
        guard selectedLand != nil else {
            showError(title: "Missing Land", message: "Please select your Land.")
            return false
        }
        
        return true
    }
    
    func showError(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegEx).evaluate(with: email)
    }
}



struct SignUpView: View {
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var landManager: LandManager
    @EnvironmentObject var profileModel: ProfileModel
    
    @StateObject var viewModel = SignUpViewModel()
    
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 40) {
            CustomTextField(placeholder: "First name", image: "person.fill", text: $viewModel.firstName)
            CustomTextField(placeholder: "Last name", image: "person.text.rectangle.fill", text: $viewModel.lastName)
            CustomTextField(placeholder: "Email", image: "envelope.fill", text: $viewModel.email)
                .keyboardType(.emailAddress)
            CustomSecureField(placeholder: "Password", image: "lock.fill", text: $viewModel.password)
            CustomTextField(placeholder: "HubId", image: "building.2.fill", text: $viewModel.hubId)

            
            CustomPicker(title: "Select your Land", options: landManager.lands, selection: $viewModel.selectedLand) { land in
                land.id.replacingOccurrences(of: "_", with: " ")
            }

//            Button {
//                Task {
//                    isLoading = true
//                    do {
//                        try await viewModel.createAccount()
//                        let loadedUser = await profileModel.loadCurrentUser()
//                        if loadedUser != nil {
//                            self.isAuthenticated = true
//                        } else {
//                            self.isAuthenticated = false
//                        }
//                    } catch {
//                        print(error)
//                    }
//                    isLoading = false
//                }
//            } label: {
//                HStack {
//                    if isLoading {
//                        ProgressView()
//                            .foregroundStyle(.white)
//                    }
//                    Text("Create account")
//                }
//                .foregroundStyle(.black)
//                .frame(maxWidth: .infinity)
//                .frame(height: 55)
//                .background(viewModel.selectedLand == nil ? .gray : .white)
//                .clipShape(RoundedRectangle(cornerRadius: 10))
//            }
//            .disabled(viewModel.selectedLand == nil)
            
            Button {
                Task {
                    // First, validate all fields
                    guard viewModel.checkSignUp() else {
                        return // If validation fails, stop here. The alert will be shown automatically.
                    }
                    
                    // If validation passes, proceed to create account
                    isLoading = true
                    do {
                        try await viewModel.createAccount()
                        let loadedUser = await profileModel.loadCurrentUser()
                        self.isAuthenticated = loadedUser != nil
                    } catch {
                        print(error)
                        viewModel.showError(title: "Signup Failed", message: error.localizedDescription)
                    }
                    isLoading = false
                }
            } label: {
                HStack {
                    if isLoading {
                        ProgressView()
                            .foregroundStyle(.white)
                    }
                    Text("Create account")
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 55)
                .background(.mouseTradeDarkBlue)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            
            
        }
        .alert(viewModel.alertTitle, isPresented: $viewModel.showAlert) {
            Button("OK") {
                viewModel.showAlert = false
            }
        } message: {
            Text(viewModel.alertMessage)
        }
        .padding(.horizontal, 32)
        .backgroundColour()
        .navigationTitle("Create Account")
    }
}


#Preview {
    NavigationStack {
        SignUpView(isAuthenticated: .constant(false))
            .preferredColorScheme(.dark)
            .environmentObject(LandManager())   // mock environment
            .environmentObject(ProfileModel()) // mock environment
    }
}
