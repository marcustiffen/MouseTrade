import SwiftUI



struct DeleteUserView: View {
//
//    @EnvironmentObject var profileModel: ProfileModel
//    
//    var body: some View {
//        Button(role: .destructive) {
//            print("Pressed")
//        } label: {
//            Text("Delete")
//        }
//    }
    
    @Binding var isAuthenticated: Bool
    
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var email = ""
    @State private var password = ""
    
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var navigateToCreateOrSignInView = false
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 10) {
            Text("Hang on! We need to double-check it's you before we go ahead with deleting your account.")
            
            TextField("Email", text: $email)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
            
            SecureField("Password", text: $password)
                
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
                }
                
            } label: {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text(isLoading ? "Deleting..." : "Delete")
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .foregroundStyle(.red)
                )
            }
            .disabled(isLoading)
            
            Spacer()
            
            NavigationLink {
                ForgotPasswordView()
            } label: {
                Text("Forgot your password?")
                    .bold()
            }
            
            Spacer()
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }
}
