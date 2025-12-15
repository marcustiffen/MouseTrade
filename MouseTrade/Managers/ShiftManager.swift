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
    
    func acceptShift(shiftId: String, acceptedBy: AcceptedByUser, userWhoAcceptedTrade: String? = nil) async throws {
        let acceptedByData = try Firestore.Encoder().encode(acceptedBy)
        let tradeUser = userWhoAcceptedTrade ?? ""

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
    

//    func getMyShiftsListener(currentUserId: String) -> AnyPublisher<[Shift], any Error> {
//        let shiftsCollection = shiftsCollection.order(by: "date", descending: true)
//        let (publisher, listener) = shiftsCollection.addSnapshotListener(as: Shift.self)
//        self.shiftsListener = listener
//        
//        return publisher
//            .map { shifts in
//                shifts.map { shift in
//                    var updatedShift = shift
//                    updatedShift.status = self.determineHomeViewDisplayStatus(shift: shift, currentUserId: currentUserId)
//                    return updatedShift
//                }
//            }
//            .eraseToAnyPublisher()
//    }
    
    func getMyShiftsListener(currentUserId: String) -> AnyPublisher<[Shift], any Error> {
        let currentDate = Date()
        let shiftsCollection = shiftsCollection
            .whereField("date", isGreaterThan: currentDate)
            .order(by: "date", descending: true)
        let (publisher, listener) = shiftsCollection.addSnapshotListener(as: Shift.self)
        self.shiftsListener = listener
        
        return publisher
            .map { shifts in
                shifts.map { shift in
                    var updatedShift = shift
                    updatedShift.status = self.determineHomeViewDisplayStatus(shift: shift, currentUserId: currentUserId)
                    return updatedShift
                }
            }
            .eraseToAnyPublisher()
    }

    
    // UPDATED: Fixed getAllShifts method with proper pagination logic
    func getAllShifts(
        dateDescending descending: Bool?,
        forLand land: String?,
        location: String?,
        status: String?,
        specificDate: Date?,
        startTime: Date?,
        endTime: Date?,
        minDurationTime: Int?,
        maxDurationTime: Int?,
        count: Int,
        lastDocument: DocumentSnapshot?
    ) async throws -> (items: [Shift], lastDocument: DocumentSnapshot?) {
        
        var query: Query = shiftsCollection
        
        query = query.whereField("date", isGreaterThan: Date())
        
        if let status {
            query = query.whereField("status", isEqualTo: status)
        }
        
        if let land {
            query = query.whereField("land", isEqualTo: land)
        }
        
        if let location {
            query = query.whereField("location", isEqualTo: location)
        }

        if let specificDate {
            let startOfDay = Calendar.current.startOfDay(for: specificDate)
            let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
            query = query.whereField("date", isGreaterThanOrEqualTo: startOfDay)
                         .whereField("date", isLessThan: endOfDay)
        }

        if let minDurationTime, let maxDurationTime {
            query = query.whereField("duration", isGreaterThanOrEqualTo: minDurationTime)
            query = query.whereField("duration", isLessThanOrEqualTo: maxDurationTime)
        }
        
        if let descending {
            query = query.order(by: "date", descending: descending)
        }

        if let lastDocument {
            query = query.start(afterDocument: lastDocument)
        }

        // Key fix: When we have time filtering, we need to fetch more documents
        // and keep track of pagination differently
        let hasTimeFiltering = startTime != nil
        let fetchSize = hasTimeFiltering ? count * 3 : count // Fetch 3x when time filtering
        
        query = query.limit(to: fetchSize)

        // We need to get both the documents and the snapshot for proper pagination with filtering
        let snapshot = try await query.getDocuments()
        let allFetchedShifts = try snapshot.documents.map { document in
            try document.data(as: Shift.self)
        }
        let originalLastDocument = snapshot.documents.last
        
        // Apply time filtering if needed
        var filteredShifts = allFetchedShifts
        if let startTime = startTime {
            filteredShifts = filterShiftsByTime(
                shifts: allFetchedShifts,
                startTime: startTime,
                endTime: endTime
            )
        }
        
        // Handle pagination properly based on filtering results
        var finalShifts: [Shift]
        var finalLastDocument: DocumentSnapshot?
        
        if hasTimeFiltering {
            // When time filtering, we need to be more careful about pagination
            if filteredShifts.count >= count {
                // We have enough filtered results
                finalShifts = Array(filteredShifts.prefix(count))
                
                // Find the DocumentSnapshot that corresponds to our last returned shift
                if let lastShiftId = finalShifts.last?.id {
                    finalLastDocument = snapshot.documents.first { doc in
                        doc.documentID == lastShiftId
                    }
                }
                
                // If we couldn't find the matching document, fall back to original approach
                if finalLastDocument == nil && filteredShifts.count > count {
                    finalLastDocument = originalLastDocument
                }
            } else {
                // We don't have enough filtered results, return what we have
                finalShifts = filteredShifts
                
                // Check if there might be more in Firestore
                if allFetchedShifts.count == fetchSize && originalLastDocument != nil {
                    // There might be more documents in Firestore that could pass the filter
                    finalLastDocument = originalLastDocument
                } else {
                    // No more documents in Firestore
                    finalLastDocument = nil
                }
            }
        } else {
            // No time filtering - simple case
            finalShifts = filteredShifts
            finalLastDocument = originalLastDocument
        }
        
        return (items: finalShifts, lastDocument: finalLastDocument)
    }
    
    
    // MARK: - Time Filtering Helper
    
    /// Filter shifts by start time range
    /// - Parameters:
    ///   - shifts: Array of shifts to filter
    ///   - startTime: Minimum start time (time component only)
    ///   - endTime: Maximum start time (time component only, optional)
    /// - Returns: Filtered array of shifts
    private func filterShiftsByTime(shifts: [Shift], startTime: Date, endTime: Date?) -> [Shift] {
        let calendar = Calendar.current
        let startTimeComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        
        return shifts.filter { shift in
            let shiftTimeComponents = calendar.dateComponents([.hour, .minute], from: shift.date)
            
            // Convert to minutes for easier comparison
            guard let startMinutes = timeComponentsToMinutes(startTimeComponents),
                  let shiftMinutes = timeComponentsToMinutes(shiftTimeComponents) else {
                return true // If conversion fails, include the shift
            }
            
            // Check if shift starts after the specified start time
            var matchesStartTime = shiftMinutes >= startMinutes
            
            // If end time is specified, check that shift starts before end time
            if let endTime = endTime {
                let endTimeComponents = calendar.dateComponents([.hour, .minute], from: endTime)
                if let endMinutes = timeComponentsToMinutes(endTimeComponents) {
                    // Handle case where end time is next day (e.g., 23:00 - 02:00)
                    if endMinutes < startMinutes {
                        // Time range spans midnight
                        matchesStartTime = shiftMinutes >= startMinutes || shiftMinutes <= endMinutes
                    } else {
                        // Normal time range within same day
                        matchesStartTime = shiftMinutes >= startMinutes && shiftMinutes <= endMinutes
                    }
                }
            }
            
            return matchesStartTime
        }
    }
    
    /// Convert time components to minutes since midnight for easier comparison
    private func timeComponentsToMinutes(_ components: DateComponents) -> Int? {
        guard let hour = components.hour, let minute = components.minute else {
            return nil
        }
        return hour * 60 + minute
    }
    
    // MARK: - Existing Methods (unchanged)
    
    func getMyOriginalShifts(currentUserId: String) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
        var query = getAllShiftsQuery()
        
        query = query.whereField("userId", isEqualTo: currentUserId)
        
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

// MARK: - My Shifts Extension (unchanged)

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
            .whereField("date", isGreaterThan: Date())
            .whereField("userId", isEqualTo: currentUserId)
            .order(by: "date", descending: true)
            .limit(to: 50)
        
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
            .whereField("date", isGreaterThan: Date())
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
                return "Traded Away"
            } else {
                return "Waiting"
            }
        } else if shift.acceptedBy?.userId == currentUserId {
            // User has accepted someone else's shift
            return "Traded For"
        }
        
        // Fallback (shouldn't happen with proper queries)
        return shift.status
    }
    
    
    
    private func determineHomeViewDisplayStatus(shift: Shift, currentUserId: String) -> String {
        if shift.userId == currentUserId {
            // User is the original poster
            if shift.acceptedBy != nil {
                return "Traded Away"
            } else {
                return "Available"
            }
        } else if shift.acceptedBy?.userId == currentUserId {
            // User has accepted someone else's shift
            return "Traded For"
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
            shift.status = "Traded For"
            return shift
        }
        
        return MyShiftsResult(
            shifts: shifts,
            lastDocument: snapshot.documents.last
        )
    }
}

struct MyShiftsResult {
    let shifts: [Shift]
    let lastDocument: DocumentSnapshot?
}
