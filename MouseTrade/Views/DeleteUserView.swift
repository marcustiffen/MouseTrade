import SwiftUI



struct DeleteUserView: View {
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var email = ""
    @State private var password = ""
    
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var navigateToCreateOrSignInView = false
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            Text("Please confirm your identity before deleting your account!")
                .bold()
                .font(.title)
            
            
            CustomTextField(placeholder: "Email", image: "envelope.fill", text: $email)
            
            CustomSecureField(placeholder: "Password", image: "lock.fill", text: $password)
                
            Button {
                // Validate inputs first
                guard !email.isEmpty, !password.isEmpty else {
                    errorMessage = "Please enter both email and password"
                    showError = true
                    return
                }
                
                Task {
                    do {
                        isLoading = true
                        try await profileModel.deleteUser(uid: profileModel.user?.uid ?? "", email: email, password: password)
                        isAuthenticated = false
                    } catch {
                        errorMessage = "Invalid email or password. Please try again."
                        showError = true
                    }
                    isLoading = true
                }
                
            } label: {
                HStack {
                    if isLoading {
                        ProgressView()
                            .foregroundStyle(.white)
                    }
                    Text(isLoading ? "Deleting..." : "Delete")
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 55)
                .background(.red)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(isLoading)
            
            Spacer()
            
            NavigationLink {
                ForgotPasswordView()
            } label: {
                Text("Forgot your password?")
                    .foregroundStyle(.white)
                    .bold()
            }
            
            Spacer()
        }
        .padding(.horizontal, 32)
        .backgroundColour()
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
}


#Preview {
    NavigationStack {
        DeleteUserView(isAuthenticated: .constant(true))
            .environmentObject(ProfileModel()) // Provide a mock ProfileModel
            .preferredColorScheme(.dark)
    }
}
