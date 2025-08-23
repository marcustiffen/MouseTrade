import FirebaseAuth
import FirebaseFirestore
import Foundation

@MainActor
class ProfileModel: ObservableObject {
    
    @Published var user: DBUser? = nil

    
    func loadCurrentUser() async -> DBUser? {
        do {
            let authedUser = try AuthenticationManager.shared.getAuthenticatedUser()
            let currentUser = try await UserManager.shared.getUser(uid: authedUser.uid)
            
            self.user = currentUser
            
            if user?.fcmToken != UserDefaults.standard.string(forKey: "FCMToken") {
                await setUserDeviceToken(uid: authedUser.uid)
            }
            
            return currentUser
        } catch {
            print("Error loading user: \(error)")
            return nil
        }
    }
    
    func setUserDeviceToken(uid: String) async {
        if let token = UserDefaults.standard.string(forKey: "FCMToken") {
            await UserManager.shared.updateFCMTokenForUser(uid: uid, token: token)
        }
    }
    
    
    func signIn(email: String, password: String) async throws {
        try await AuthenticationManager.shared.signInUser(email: email, password: password)
    }
    
    
    func signOut() throws {
        try Auth.auth().signOut()
        self.user = nil
        print("User on device: \(String(describing: user))")
    }
    
    func deleteUser(uid: String, email: String, password: String) async throws {
        guard let user = Auth.auth().currentUser else {
            throw ProfileModelError.userNotFound
        }

        let credential = EmailAuthProvider.credential(withEmail: email, password: password)

        // Convert callback-based reauthenticate to async/await
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            user.reauthenticate(with: credential) { authResult, error in
                if let error = error {
                    print("Reauthentication failed: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: ())
            }
        }
        
        try await UserManager.shared.deleteUser(uid: uid)
        
        // Convert callback-based delete to async/await
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            user.delete { error in
                if let error = error {
                    print("Failed to delete user from Auth: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                    return
                }
                print("Firebase Auth user deleted successfully")
                continuation.resume(returning: ())
            }
        }
        
        
        self.user = nil
    }
}


enum ProfileModelError: Error, LocalizedError {
    case invalidCredentials
    case userNotFound
    case networkError
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid email or password"
        case .userNotFound:
            return "User not found"
        case .networkError:
            return "Network error occurred"
        case .unknown:
            return "An unknown error occurred"
        }
    }
}
