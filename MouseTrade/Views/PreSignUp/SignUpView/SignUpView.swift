import SwiftUI
import FirebaseFirestore



struct SignUpView: View {
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var landManager: LandManager
    @EnvironmentObject var profileModel: ProfileModel
    
    @StateObject var viewModel = SignUpViewModel()
    
    @State private var isLoading = false
    
    var body: some View {
//        VStack(spacing: 40) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 40) {
                    CustomTextField(placeholder: "First name", image: "person.fill", text: $viewModel.firstName)
                    CustomTextField(placeholder: "Last name", image: "person.text.rectangle.fill", text: $viewModel.lastName)
                    CustomTextField(placeholder: "Email", image: "envelope.fill", text: $viewModel.email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                    CustomSecureField(placeholder: "Password", image: "lock.fill", text: $viewModel.password)
                    CustomTextField(placeholder: "HubId", image: "building.2.fill", text: $viewModel.hubId)
                    
                    
                    CustomPicker(title: "Select your Land", options: landManager.lands, selection: $viewModel.selectedLand) { land in
                        land.id.replacingOccurrences(of: "_", with: " ")
                }
                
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
                        Text(isLoading ? "Creating account..." : "Create account")
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 55)
                    .background(.mouseTradeDarkBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                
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
