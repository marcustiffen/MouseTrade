import SwiftUI


@MainActor
class EditProfileViewModel: ObservableObject {
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var alertTitle = ""
    
    
    func resetPassword(email: String) async throws {
        try await AuthenticationManager.shared.sendPasswordResetEmail(to: email)
        alertTitle = "Password Reset"
        alertMessage = "E-mail sent to send reset password link."
        showAlert = true
    }
    
    func updateSelectedLand(_ land: Land, uid: String) async throws {
        try await UserManager.shared.updateSelectedLand(uid: uid, selectedLand: land)
    }
    
    
    func updateName(_ name: String, uid: String) async throws {
        try await AuthenticationManager.shared.updateName(name: name)
        try await UserManager.shared.updateName(uid: uid, name: name)
    }
    
    func updateHubId(_ hubId: String, uid: String) async throws {
        try await UserManager.shared.updateHubId(uid: uid, hubId: hubId)
    }
}
