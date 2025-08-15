import SwiftUI



struct ForgotPasswordView: View {
    @State private var email = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    

    var body: some View {
        VStack(spacing: 40) {
            
            Text("Input your email to reset your password")
            
            Spacer()

            TextField("Enter your email", text: $email)

            Button {
                Task {
                    await resetPassword()
                }
            } label: {
                Text("Send password reset e-mail")
                    .padding(.vertical, 10)
            }
            .background(
                Rectangle()
                    .clipShape(.rect(cornerRadius: 10))
            )
            
            Spacer()
        }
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
