import Combine
import CoreLocation
import Foundation
import FirebaseFirestore



class UserManager: ObservableObject {
    
    private let db = Firestore.firestore()
    
    static let shared = UserManager()
    
    private let encoder: Firestore.Encoder = {
        let encoder = Firestore.Encoder()
        return encoder
    }()
    
    private let decoder: Firestore.Decoder = {
        let decoder = Firestore.Decoder()
        return decoder
    }()
    
    private var usersListener: ListenerRegistration?
    
    private func usersCollection() -> CollectionReference {
        db.collection("users")
    }
    
    private func userDocument(uid: String) -> DocumentReference {
        usersCollection().document(uid)
    }
    
    func createNewUser(user: DBUser) async throws {
        try userDocument(uid: user.uid).setData(from: user, merge: false)
    }
    
    
    func deleteUser(uid: String) async throws {
        try await userDocument(uid: uid).delete()
    }
    
    
    func getUser(uid: String) async throws -> DBUser? {
        try await userDocument(uid: uid).getDocument(as: DBUser.self)
    }
    
//    func updateSelectedLand(uid: String, selectedLand: Land) async throws {
//        try await userDocument(uid: uid).setData(["selectedLand": selectedLand], merge: true)
//    }
    
    func updateSelectedLand(uid: String, selectedLand: Land) async throws {
        let data = try Firestore.Encoder().encode(selectedLand) // Converts to [String: Any]
        try await userDocument(uid: uid).setData(["selectedLand": data], merge: true)
    }
    
    
    func updateHubId(uid: String, hubId: String) async throws {
        try await userDocument(uid: uid).setData(["hubId": hubId], merge: true)
    }
    
    func updateName(uid: String, name: String) async throws {
        try await userDocument(uid: uid).setData(["name": name], merge: true)
    }
    
    func updateFCMTokenForUser(uid: String, token: String) async {
        do {
            try await userDocument(uid: uid).setData(["fcmToken": token], merge: true)
        } catch {
            print("Error fetching or updating FCM token: \(error)")
        }
    }

}
