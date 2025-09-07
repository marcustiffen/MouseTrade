import SwiftUI


struct SignInView: View {
    
    @Binding var isAuthenticated: Bool
    @EnvironmentObject var profileModel: ProfileModel
    
    @State private var email: String = ""
    @State private var password: String = ""
    
    @State private var showAlert = false
    @State private var isLoading = false
    
    @State private var isPresentEULA = false
    @State private var isPresentPrivacyPolicy = false
    
    var body: some View {
        VStack(spacing: 20) {
            
            Text("MouseTrade")
                .font(.system(size: 40)).fontWeight(.bold)
                .foregroundStyle(.white)
                .padding(.top, 80)
            
            Spacer()
            
            CustomTextField(placeholder: "Email", image: "envelope.fill", text: $email)
                .autocorrectionDisabled(true)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
            CustomSecureField(placeholder: "Password", image: "lock.fill", text: $password)
            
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
//                    Text("Sign in")
                    Text(isLoading ? "Signing in..." : "Sign in")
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
            
            VStack(alignment: .center) {
                Text("By creating an account with with MouseTrade")
                
                Group {
                    Text("you agree to our ") + Text("Privacy policy ").bold() + Text("and agree")
                }
                .onTapGesture {
                    isPresentPrivacyPolicy = true
                }
                
                Group {
                    Text("to our ") + Text("End User License Agreement (EULA)").bold()
                }
                .onTapGesture {
                    isPresentEULA = true
                }
            }
            .multilineTextAlignment(.center)
            .font(.caption)
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .cornerRadius(8)
            
            Text("Not associated with Walt Disney Company or its affiliates.")
                .multilineTextAlignment(.center)
                .font(.caption)
                .foregroundStyle(.gray)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
            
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
        .navigationTitle("")
        .padding(.horizontal, 32)
        .backgroundColour()
        .alert("Error Signing In", isPresented: $showAlert) {
            Button("OK") {
                showAlert = false
            }
        } message: {
            Text("Invalid Credentials")
        }
        .sheet(isPresented: $isPresentEULA) {
            NavigationStack {
                WebView(url: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    .ignoresSafeArea()
                    .navigationTitle("EULA")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .sheet(isPresented: $isPresentPrivacyPolicy) {
            NavigationStack {
                WebView(url: URL(string: "https://www.mousetrade.app/privacy-policy")!)
//                WebView(url: URL(string: "https://www.mousetrade.app/home")!)
                    .ignoresSafeArea()
                    .navigationTitle("Privacy Policy")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}



#Preview {
    NavigationStack {
        SignInView(isAuthenticated: .constant(false))
            .environmentObject(ProfileModel())
    }
}

