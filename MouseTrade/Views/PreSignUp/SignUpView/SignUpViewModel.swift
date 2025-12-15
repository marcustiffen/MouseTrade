import SwiftUI
import Foundation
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
