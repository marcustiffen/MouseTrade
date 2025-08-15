import Foundation
import FirebaseFirestore


class LandManager: ObservableObject {
    
    @Published var lands: [Land] = []
    
    private let db = Firestore.firestore()
    
    static let shared = LandManager()
    
    init() {
        Task {
            await loadLands()
        }
    }
    
    func loadLands() async {
        do {
            let snapshot = try await db.collection("lands").getDocuments()
            let decodedLands = try snapshot.documents.compactMap { doc in
                try doc.data(as: Land.self)
            }
            await MainActor.run {
                self.lands = decodedLands
            }
        } catch {
            print(error.localizedDescription)
        }
    }
}
