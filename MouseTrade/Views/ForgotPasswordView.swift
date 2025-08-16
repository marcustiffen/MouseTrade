import SwiftUI



struct ForgotPasswordView: View {
    @State private var email = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    @State private var isLoading = false
    

    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            Text("Input your email to reset your password")
                .foregroundStyle(.white)
                .font(.title).bold()
            
//            Spacer()

//            TextField("Enter your email", text: $email)
            CustomTextField(placeholder: "Enter your email", image: "envelope.fill", text: $email)
                .keyboardType(.emailAddress)

            Button {
                Task {
                    isLoading = true
                    await resetPassword()
                    isLoading = false
                }
            } label: {
//                Text("Send password reset e-mail")
//                    .padding(.vertical, 10)
                HStack {
                    if isLoading {
                        ProgressView()
                            .foregroundStyle(.white)
                    }
                    Text("Send password reset e-mail")
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 55)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .background(
                Rectangle()
                    .clipShape(.rect(cornerRadius: 10))
            )
            
            Spacer()
        }
        .padding(.horizontal, 32)
        .backgroundColour()
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Password Reset"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
    }

    private func resetPassword() async {
        do {
            try await AuthenticationManager.shared.sendPasswordResetEmail(to: email)
            alertMessage = "A password reset email has been sent to \(email). Please check your inbox."
        } catch {
            alertMessage = "Failed to send reset email: \(error.localizedDescription)"
        }
        showAlert = true
    }
}


#Preview {
    NavigationStack {
        ForgotPasswordView()
    }
}

