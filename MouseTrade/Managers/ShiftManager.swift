import Combine
import CoreLocation
import Foundation
import FirebaseFirestore
import FirebaseAuth



class ShiftManager: ObservableObject {
    
    @Published var shifts: [Shift] = []
    
    private let db = Firestore.firestore()
    
    static let shared = ShiftManager()
    
    private let encoder: Firestore.Encoder = {
        let encoder = Firestore.Encoder()
        return encoder
    }()
    
    private let decoder: Firestore.Decoder = {
        let decoder = Firestore.Decoder()
        return decoder
    }()
    
    private var shiftsListener: ListenerRegistration?
    
    private let shiftsCollection = Firestore.firestore().collection("shifts")
    
    private func shiftDocument(id: String) -> DocumentReference {
        shiftsCollection.document(id)
    }
    
//    func acceptShift(shiftId: String, acceptedBy: AcceptedByUser) async throws {
//        try await shiftDocument(id: shiftId).updateData(
//            [
//                "status": "unavailable",
////                "userWhoAcceptedTrade": userWhoAcceptedTrade ?? "",
//                "acceptedBy": try Firestore.Encoder().encode(acceptedBy)
//            ]
//        )
//    }
    
    func acceptShift(shiftId: String, acceptedBy: AcceptedByUser, userWhoAcceptedTrade: String? = nil) async throws {
        let acceptedByData = try Firestore.Encoder().encode(acceptedBy)
        let tradeUser = userWhoAcceptedTrade ?? "" // explicitly a String

        try await shiftDocument(id: shiftId).updateData([
            "status": "unavailable",
            "userWhoAcceptedTrade": tradeUser,
            "acceptedBy": acceptedByData
        ])
    }

    
    func createNewShift(shift: Shift) async throws {
        try shiftDocument(id: shift.id).setData(from: shift, merge: false)
    }
    
    
    func deleteShift(id: String) async throws {
        try await shiftDocument(id: id).delete()
    }
    
    
    func getShift(id: String) async throws -> Shift? {
        try await shiftDocument(id: id).getDocument(as: Shift.self)
    }
    
    private func getAllShiftsQuery() -> Query {
        shiftsCollection
    }
    
    private func getAllShiftsSortedByAvailabilityQuery() -> Query {
        shiftsCollection
            .whereField("status", isEqualTo: "available")
    }
    
    private func getAllShiftsSortedByLandQuery(landName: String) -> Query {
        shiftsCollection
            .whereField("land", isEqualTo: landName)
    }
    
    private func getAllShiftsSortedByLocationsQuery(location: String) -> Query {
        shiftsCollection
            .whereField("location", isEqualTo: location)
    }
    
    private func getAllShiftsSortedByDateQuery(descending: Bool) -> Query {
        shiftsCollection
            .order(by: "date", descending: descending)
    }
    
    func getAllShifts(dateDescending descending: Bool?, forLand land: String?, location: String?, status: String?, count: Int, lastDocument: DocumentSnapshot?) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
        
        var query: Query = shiftsCollection
        
        if let status {
            query = query.whereField("status", isEqualTo: status)
        }
        
        if let land {
            query = query.whereField("land", isEqualTo: land)
        }
        
        if let location {
            query = query.whereField("location", isEqualTo: location)
        }

        if let descending {
            query = query.order(by: "date", descending: descending)
        }

        // Apply pagination
        if let lastDocument {
            query = query.start(afterDocument: lastDocument)
        }

        query = query.limit(to: count)

        // Execute the query
        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
        return (shifts: result.items, lastDocument: result.lastDocument)
    }
    
    func getMyOriginalShifts(currentUserId: String) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
        var query = getAllShiftsQuery()
        
        // Convert AcceptedByUser struct to Firestore dictionary
//        let acceptedByDict: [String: Any] = [
//            "userId": acceptedBy.userId,
//            "userName": acceptedBy.userName,
//            "hubId": acceptedBy.hubId
//        ]
        
        query = query.whereField("userId", isEqualTo: currentUserId)
//        query = query.whereField("acceptedBy", isEqualTo: acceptedByDict)
        
        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
        return (shifts: result.items, lastDocument: result.lastDocument)
    }
    
    
    func getMySwappedShifts(acceptedBy: AcceptedByUser) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
        var query = getAllShiftsQuery()
        
        // Convert AcceptedByUser struct to Firestore dictionary
        let acceptedByDict: [String: Any] = [
            "userId": acceptedBy.userId,
            "userName": acceptedBy.userName,
            "hubId": acceptedBy.hubId
        ]
        
        query = query.whereField("acceptedBy", isEqualTo: acceptedByDict)
        
        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
        return (shifts: result.items, lastDocument: result.lastDocument)
    }

}


extension ShiftManager {
    
    /// Efficiently retrieves all shifts for the current user (posted by them OR accepted by them)
    /// - Parameter currentUserId: The current user's ID
    /// - Returns: MyShiftsResult with shifts sorted by date (most recent first) and proper status
    func getMyShifts(currentUserId: String) async throws -> MyShiftsResult {
        
        // Run both queries concurrently for better performance
        async let postedShiftsTask = getMyPostedShifts(currentUserId: currentUserId)
        async let acceptedShiftsTask = getMyAcceptedShifts(currentUserId: currentUserId)
        
        // Wait for both queries to complete
        let (postedResult, acceptedResult) = try await (postedShiftsTask, acceptedShiftsTask)
        
        // Merge and process results
        var allShifts = postedResult.shifts + acceptedResult.shifts
        
        // Remove duplicates (in case a user posted and accepted the same shift somehow)
        allShifts = removeDuplicates(from: allShifts)
        
        // Set proper display status for each shift
        allShifts = allShifts.map { shift in
            var updatedShift = shift
            updatedShift.status = determineDisplayStatus(shift: shift, currentUserId: currentUserId)
            return updatedShift
        }
        
        // Sort by date (most recent first)
        allShifts.sort { $0.date > $1.date }
        
        return MyShiftsResult(
            shifts: allShifts,
            lastDocument: nil // Combined result doesn't support pagination
        )
    }
    
    /// Get shifts posted by the current user
    private func getMyPostedShifts(currentUserId: String) async throws -> MyShiftsResult {
        let query = db.collection("shifts")
            .whereField("userId", isEqualTo: currentUserId)
            .order(by: "date", descending: true)
            .limit(to: 50) // Reasonable limit to prevent excessive reads
        
        let snapshot = try await query.getDocuments()
        let shifts = try snapshot.documents.compactMap { document in
            try document.data(as: Shift.self)
        }
        
        return MyShiftsResult(
            shifts: shifts,
            lastDocument: snapshot.documents.last
        )
    }
    
    /// Get shifts accepted by the current user
    private func getMyAcceptedShifts(currentUserId: String) async throws -> MyShiftsResult {
        let query = db.collection("shifts")
            .whereField("acceptedBy.userId", isEqualTo: currentUserId)
            .order(by: "date", descending: true)
            .limit(to: 50) // Reasonable limit to prevent excessive reads
        
        let snapshot = try await query.getDocuments()
        let shifts = try snapshot.documents.compactMap { document in
            try document.data(as: Shift.self)
        }
        
        return MyShiftsResult(
            shifts: shifts,
            lastDocument: snapshot.documents.last
        )
    }
    
    /// Determine the display status for a shift based on the current user's relationship to it
    private func determineDisplayStatus(shift: Shift, currentUserId: String) -> String {
        if shift.userId == currentUserId {
            // User is the original poster
            if shift.acceptedBy != nil {
                return "Swapped"
            } else {
                return "Waiting"
            }
        } else if shift.acceptedBy?.userId == currentUserId {
            // User has accepted someone else's shift
            return "Taken"
        }
        
        // Fallback (shouldn't happen with proper queries)
        return shift.status
    }
    
    /// Remove duplicate shifts based on ID
    private func removeDuplicates(from shifts: [Shift]) -> [Shift] {
        var seen = Set<String>()
        return shifts.filter { shift in
            if seen.contains(shift.id) {
                return false
            } else {
                seen.insert(shift.id)
                return true
            }
        }
    }
    
    
    /// Get paginated shifts posted by the current user
    func getMyPostedShifts(currentUserId: String, lastDocument: DocumentSnapshot? = nil, limit: Int = 20) async throws -> MyShiftsResult {
        var query = db.collection("shifts")
            .whereField("userId", isEqualTo: currentUserId)
            .order(by: "date", descending: true)
            .limit(to: limit)
        
        if let lastDocument = lastDocument {
            query = query.start(afterDocument: lastDocument)
        }
        
        let snapshot = try await query.getDocuments()
        let shifts = try snapshot.documents.compactMap { document in
            var shift = try document.data(as: Shift.self)
            // Set status for posted shifts
            if shift.acceptedBy != nil {
                shift.status = "swapped"
            } else {
                shift.status = "waiting"
            }
            return shift
        }
        
        return MyShiftsResult(
            shifts: shifts,
            lastDocument: snapshot.documents.last
        )
    }
    
    /// Get paginated shifts accepted by the current user
    func getMyAcceptedShifts(currentUserId: String, lastDocument: DocumentSnapshot? = nil, limit: Int = 20) async throws -> MyShiftsResult {
        var query = db.collection("shifts")
            .whereField("acceptedBy.userId", isEqualTo: currentUserId)
            .order(by: "date", descending: true)
            .limit(to: limit)
        
        if let lastDocument = lastDocument {
            query = query.start(afterDocument: lastDocument)
        }
        
        let snapshot = try await query.getDocuments()
        let shifts = try snapshot.documents.compactMap { document in
            var shift = try document.data(as: Shift.self)
            // Set status for accepted shifts
            shift.status = "taken"
            return shift
        }
        
        return MyShiftsResult(
            shifts: shifts,
            lastDocument: snapshot.documents.last
        )
    }
    
    func updateShift(_ shift: Shift) async throws {
        let shiftData: [String: Any] = [
            "land": shift.land,
            "location": shift.location,
            "date": shift.date,
            "duration": shift.duration,
        ]
        
        try await shiftDocument(id: shift.id).updateData(shiftData)
    }
}



struct MyShiftsResult {
    let shifts: [Shift]
    let lastDocument: DocumentSnapshot?
}
