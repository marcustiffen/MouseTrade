import SwiftUI


struct SignInView: View {
    
    @Binding var isAuthenticated: Bool
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var email: String = ""
    @State private var password: String = ""
    
    @State private var showAlert = false
    
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 20) {
            
            Text("MouseTrade")
                .font(.system(size: 40)).fontWeight(.bold)
                .foregroundStyle(.white)
                .padding(.top, 80)
            
            Spacer()
            
            CustomTextField(placeholder: "Email", image: "envelope.fill", text: $email)
            CustomTextField(placeholder: "Password", image: "lock.fill", text: $password)
            
            Button {
                Task {
                    isLoading = true
                    do {
                        try await profileModel.signIn(email: email, password: password)
                        let loadedUser = await profileModel.loadCurrentUser()
                        if loadedUser != nil {
                            self.isAuthenticated = true
                        } else {
                            self.isAuthenticated = false
                        }
                    } catch {
                        showAlert = true
                    }
                    isLoading = false
                }
            } label: {
                HStack {
                    if isLoading {
                        ProgressView()
                            .foregroundStyle(.white)
                    }
                    Text("Sign in")
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 55)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            
            
            NavigationLink {
                SignUpView(isAuthenticated: $isAuthenticated)
                    .environmentObject(profileModel)
            } label: {
                Text("Create account")
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 55)
                    .background(.mouseTradeDarkBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            
            Spacer()
            
            NavigationLink {
                ForgotPasswordView()
            } label: {
                Group {
                    Text("Forgot Password? ") + Text("Click here").bold()
                }
                .foregroundStyle(.white)
                .padding(.bottom, 20)
            }
        }
        .padding(.horizontal, 32)
        .backgroundColour()
        .alert("Error Signing In", isPresented: $showAlert) {
            Button("OK") {
                showAlert = false
            }
        } message: {
            Text("Invalid Credentials")
        }
    }
}



#Preview {
    NavigationStack {
        SignInView(isAuthenticated: .constant(false))
            .environmentObject(ProfileModel())
    }
}

