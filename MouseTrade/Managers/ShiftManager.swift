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
    
 
    //OG
//    func getAllShifts(dateDescending descending: Bool?, forLand land: String?, location: String?, status: String?, count: Int, lastDocument: DocumentSnapshot?) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
//
//        var query: Query = shiftsCollection
//        
//        if let status {
//            query = query.whereField("status", isEqualTo: status)
//        }
//        
//        if let land {
//            query = query.whereField("land", isEqualTo: land)
//        }
//        
//        if let location {
//            query = query.whereField("location", isEqualTo: location)
//        }
//
//        if let descending {
//            query = query.order(by: "date", descending: descending)
//        }
//
//        // Apply pagination
//        if let lastDocument {
//            query = query.start(afterDocument: lastDocument)
//        }
//
//        query = query.limit(to: count)
//
//        // Execute the query
//        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
//        return (shifts: result.items, lastDocument: result.lastDocument)
//    }
    func getAllShifts(dateDescending descending: Bool?, forLand land: String?, location: String?, status: String?, specificDate: Date?, /*startTime: Date?,*/ minDurationTime: Int?, maxDurationTime: Int?, count: Int, lastDocument: DocumentSnapshot?) async throws -> (items: [Shift], lastDocument: DocumentSnapshot?) {
        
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

        if let specificDate {
            // Match shifts on the same calendar day (ignoring time of day)
            let startOfDay = Calendar.current.startOfDay(for: specificDate)
            let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
            query = query.whereField("date", isGreaterThanOrEqualTo: startOfDay)
                         .whereField("date", isLessThan: endOfDay)
        }
        
//        if let startTime {
//            // Since "date" includes time, filter by shifts starting at this time
//            query = query.whereField("date", isEqualTo: startTime)
//        }

        if let minDurationTime, let maxDurationTime {
//            query = query.whereField("duration", isEqualTo: duration)
            query = query.whereField("duration", isGreaterThanOrEqualTo: minDurationTime)
            query = query.whereField("duration", isLessThanOrEqualTo: maxDurationTime)
        }
        
        if let descending {
            query = query.order(by: "date", descending: descending)
        }

        if let lastDocument {
            query = query.start(afterDocument: lastDocument)
        }

        query = query.limit(to: count)

//        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
//        return (shifts: result.items, lastDocument: result.lastDocument)
        
        return try await query
            .startOptionally(afterDocument: lastDocument)
            .getDocumentsWithSnapshot(as: Shift.self)
    }

    
    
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
                return "Traded Away"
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


//import Combine
//import CoreLocation
//import Foundation
//import FirebaseFirestore
//import FirebaseAuth
//
//class ShiftManager: ObservableObject {
//    
//    @Published var shifts: [Shift] = []
//    
//    private let db = Firestore.firestore()
//    
//    static let shared = ShiftManager()
//    
//    private let encoder: Firestore.Encoder = {
//        let encoder = Firestore.Encoder()
//        return encoder
//    }()
//    
//    private let decoder: Firestore.Decoder = {
//        let decoder = Firestore.Decoder()
//        return decoder
//    }()
//    
//    private var shiftsListener: ListenerRegistration?
//    
//    private let shiftsCollection = Firestore.firestore().collection("shifts")
//    
//    private func shiftDocument(id: String) -> DocumentReference {
//        shiftsCollection.document(id)
//    }
//    
//    // MARK: - Feature 1: Pending State Management
//    
//    /// Mark shifts as pending when a trade request is submitted
//    func markShiftsAsPending(shiftIds: [String]) async throws {
//        let batch = db.batch()
//        
//        for shiftId in shiftIds {
//            let shiftRef = shiftDocument(id: shiftId)
//            batch.updateData(["status": "pending"], forDocument: shiftRef)
//        }
//        
//        try await batch.commit()
//    }
//    
//    /// Restore shifts to waiting status when trade is declined
//    func restoreShiftsToWaiting(shiftIds: [String]) async throws {
//        let batch = db.batch()
//        
//        for shiftId in shiftIds {
//            let shiftRef = shiftDocument(id: shiftId)
//            batch.updateData(["status": "available"], forDocument: shiftRef)
//        }
//        
//        try await batch.commit()
//    }
//    
//    /// Check if shifts are still available before allowing trade request
//    func validateShiftsAvailability(shiftIds: [String]) async throws -> Bool {
//        let batch = shiftIds.map { shiftDocument(id: $0) }
//        
//        for shiftRef in batch {
//            let document = try await shiftRef.getDocument()
//            guard let data = document.data(),
//                  let status = data["status"] as? String,
//                  status == "available" else {
//                return false
//            }
//        }
//        
//        return true
//    }
//    
//    func acceptShift(shiftId: String, acceptedBy: AcceptedByUser, userWhoAcceptedTrade: String? = nil) async throws {
//        let acceptedByData = try Firestore.Encoder().encode(acceptedBy)
//        let tradeUser = userWhoAcceptedTrade ?? ""
//
//        try await shiftDocument(id: shiftId).updateData([
//            "status": "unavailable",
//            "userWhoAcceptedTrade": tradeUser,
//            "acceptedBy": acceptedByData
//        ])
//    }
//    
//    func createNewShift(shift: Shift) async throws {
//        try shiftDocument(id: shift.id).setData(from: shift, merge: false)
//    }
//    
//    func deleteShift(id: String) async throws {
//        try await shiftDocument(id: id).delete()
//    }
//    
//    func getShift(id: String) async throws -> Shift? {
//        try await shiftDocument(id: id).getDocument(as: Shift.self)
//    }
//    
//    // MARK: - Feature 2: Enhanced Filtering with Duration, Date, and Time
//    
//    struct ShiftFilters {
//        var land: String?
//        var location: String?
//        var status: String?
//        var duration: Int? // 4, 8, 12 hours as integers
//        var specificDate: Date?
//        var startTimeRange: (start: Date?, end: Date?)? // Actual time objects
//        var dateDescending: Bool?
//    }
//    
//    func getAllShifts(filters: ShiftFilters, count: Int, lastDocument: DocumentSnapshot?) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
//        
//        var query: Query = shiftsCollection
//        
//        // Apply basic filters
//        if let status = filters.status {
//            query = query.whereField("status", isEqualTo: status)
//        }
//        
//        if let land = filters.land {
//            query = query.whereField("land", isEqualTo: land)
//        }
//        
//        if let location = filters.location {
//            query = query.whereField("location", isEqualTo: location)
//        }
//        
//        // Duration filter
//        if let duration = filters.duration {
//            query = query.whereField("duration", isEqualTo: duration)
//        }
//        
//        // Specific date filter
//        if let specificDate = filters.specificDate {
//            let calendar = Calendar.current
//            let startOfDay = calendar.startOfDay(for: specificDate)
//            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
//            
//            query = query
//                .whereField("date", isGreaterThanOrEqualTo: startOfDay)
//                .whereField("date", isLessThan: endOfDay)
//        }
//        
//        // Start time filter (assuming you have startTime as Date field)
////        if let timeRange = filters.startTimeRange,
////           let startTime = timeRange.start,
////           let endTime = timeRange.end {
////            query = query
////                .whereField("startTime", isGreaterThanOrEqualTo: startTime)
////                .whereField("startTime", isLessThanOrEqualTo: endTime)
////        }
//        
//        // Apply sorting
//        if let descending = filters.dateDescending {
//            query = query.order(by: "date", descending: descending)
//        }
//        
//        // Apply pagination
//        if let lastDocument = lastDocument {
//            query = query.start(afterDocument: lastDocument)
//        }
//        
//        query = query.limit(to: count)
//        
//        // Execute the query
//        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
//        return (shifts: result.items, lastDocument: result.lastDocument)
//    }
//    
//    // Legacy method for backward compatibility
//    func getAllShifts(dateDescending descending: Bool?, forLand land: String?, location: String?, status: String?, count: Int, lastDocument: DocumentSnapshot?) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
//        
//        let filters = ShiftFilters(
//            land: land,
//            location: location,
//            status: status,
//            duration: nil,
//            specificDate: nil,
//            startTimeRange: nil,
//            dateDescending: descending
//        )
//        
//        return try await getAllShifts(filters: filters, count: count, lastDocument: lastDocument)
//    }
//    
//    // MARK: - Feature 3: Week Validation Helper
//    
//    /// Get the Sunday-Saturday week boundaries for a given date
//    static func getWeekBoundaries(for date: Date) -> (start: Date, end: Date) {
//        let calendar = Calendar.current
//        
//        // Find the start of the week (Sunday)
//        let weekday = calendar.component(.weekday, from: date)
//        let daysFromSunday = weekday - 1 // Sunday is 1, so we subtract 1
//        
//        let startOfWeek = calendar.date(byAdding: .day, value: -daysFromSunday, to: calendar.startOfDay(for: date))!
//        let endOfWeek = calendar.date(byAdding: .day, value: 6, to: startOfWeek)!
//        let endOfWeekDay = calendar.date(byAdding: .second, value: 86399, to: endOfWeek)! // End of Saturday
//        
//        return (start: startOfWeek, end: endOfWeekDay)
//    }
//    
//    /// Validate that two shifts are in the same Sunday-Saturday week
//    static func areShiftsInSameWeek(_ shift1: Shift, _ shift2: Shift) -> Bool {
//        let week1 = getWeekBoundaries(for: shift1.date)
//        let week2 = getWeekBoundaries(for: shift2.date)
//        
//        return week1.start == week2.start
//    }
//    
//    /// Validate that shift dates are in the same week
//    static func areDatesInSameWeek(_ date1: Date, _ date2: Date) -> Bool {
//        let week1 = getWeekBoundaries(for: date1)
//        let week2 = getWeekBoundaries(for: date2)
//        
//        return week1.start == week2.start
//    }
//    
//    // MARK: - Existing Methods (unchanged)
//    
//    func getMyOriginalShifts(currentUserId: String) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
//        var query = getAllShiftsQuery()
//        query = query.whereField("userId", isEqualTo: currentUserId)
//        
//        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
//        return (shifts: result.items, lastDocument: result.lastDocument)
//    }
//    
//    func getMySwappedShifts(acceptedBy: AcceptedByUser) async throws -> (shifts: [Shift], lastDocument: DocumentSnapshot?) {
//        var query = getAllShiftsQuery()
//        
//        let acceptedByDict: [String: Any] = [
//            "userId": acceptedBy.userId,
//            "userName": acceptedBy.userName,
//            "hubId": acceptedBy.hubId
//        ]
//        
//        query = query.whereField("acceptedBy", isEqualTo: acceptedByDict)
//        
//        let result = try await query.getDocumentsWithSnapshot(as: Shift.self)
//        return (shifts: result.items, lastDocument: result.lastDocument)
//    }
//    
//    private func getAllShiftsQuery() -> Query {
//        shiftsCollection
//    }
//    
//    private func getAllShiftsSortedByAvailabilityQuery() -> Query {
//        shiftsCollection
//            .whereField("status", isEqualTo: "available")
//    }
//    
//    private func getAllShiftsSortedByLandQuery(landName: String) -> Query {
//        shiftsCollection
//            .whereField("land", isEqualTo: landName)
//    }
//    
//    private func getAllShiftsSortedByLocationsQuery(location: String) -> Query {
//        shiftsCollection
//            .whereField("location", isEqualTo: location)
//    }
//    
//    private func getAllShiftsSortedByDateQuery(descending: Bool) -> Query {
//        shiftsCollection
//            .order(by: "date", descending: descending)
//    }
//}
//
//// MARK: - My Shifts Extension (unchanged)
//
//extension ShiftManager {
//    
//    func getMyShifts(currentUserId: String) async throws -> MyShiftsResult {
//        async let postedShiftsTask = getMyPostedShifts(currentUserId: currentUserId)
//        async let acceptedShiftsTask = getMyAcceptedShifts(currentUserId: currentUserId)
//        
//        let (postedResult, acceptedResult) = try await (postedShiftsTask, acceptedShiftsTask)
//        
//        var allShifts = postedResult.shifts + acceptedResult.shifts
//        allShifts = removeDuplicates(from: allShifts)
//        
//        allShifts = allShifts.map { shift in
//            var updatedShift = shift
//            updatedShift.status = determineDisplayStatus(shift: shift, currentUserId: currentUserId)
//            return updatedShift
//        }
//        
//        allShifts.sort { $0.date > $1.date }
//        
//        return MyShiftsResult(
//            shifts: allShifts,
//            lastDocument: nil
//        )
//    }
//    
//    private func getMyPostedShifts(currentUserId: String) async throws -> MyShiftsResult {
//        let query = db.collection("shifts")
//            .whereField("userId", isEqualTo: currentUserId)
//            .order(by: "date", descending: true)
//            .limit(to: 50)
//        
//        let snapshot = try await query.getDocuments()
//        let shifts = try snapshot.documents.compactMap { document in
//            try document.data(as: Shift.self)
//        }
//        
//        return MyShiftsResult(
//            shifts: shifts,
//            lastDocument: snapshot.documents.last
//        )
//    }
//    
//    private func getMyAcceptedShifts(currentUserId: String) async throws -> MyShiftsResult {
//        let query = db.collection("shifts")
//            .whereField("acceptedBy.userId", isEqualTo: currentUserId)
//            .order(by: "date", descending: true)
//            .limit(to: 50)
//        
//        let snapshot = try await query.getDocuments()
//        let shifts = try snapshot.documents.compactMap { document in
//            try document.data(as: Shift.self)
//        }
//        
//        return MyShiftsResult(
//            shifts: shifts,
//            lastDocument: snapshot.documents.last
//        )
//    }
//    
//    private func determineDisplayStatus(shift: Shift, currentUserId: String) -> String {
//        if shift.userId == currentUserId {
//            if shift.acceptedBy != nil {
//                return "Traded Away"
//            } else {
//                return "Waiting"
//            }
//        } else if shift.acceptedBy?.userId == currentUserId {
//            return "Taken"
//        }
//        
//        return shift.status
//    }
//    
//    private func removeDuplicates(from shifts: [Shift]) -> [Shift] {
//        var seen = Set<String>()
//        return shifts.filter { shift in
//            if seen.contains(shift.id) {
//                return false
//            } else {
//                seen.insert(shift.id)
//                return true
//            }
//        }
//    }
//    
//    func getMyPostedShifts(currentUserId: String, lastDocument: DocumentSnapshot? = nil, limit: Int = 20) async throws -> MyShiftsResult {
//        var query = db.collection("shifts")
//            .whereField("userId", isEqualTo: currentUserId)
//            .order(by: "date", descending: true)
//            .limit(to: limit)
//        
//        if let lastDocument = lastDocument {
//            query = query.start(afterDocument: lastDocument)
//        }
//        
//        let snapshot = try await query.getDocuments()
//        let shifts = try snapshot.documents.compactMap { document in
//            var shift = try document.data(as: Shift.self)
//            if shift.acceptedBy != nil {
//                shift.status = "swapped"
//            } else {
//                shift.status = "waiting"
//            }
//            return shift
//        }
//        
//        return MyShiftsResult(
//            shifts: shifts,
//            lastDocument: snapshot.documents.last
//        )
//    }
//    
//    func getMyAcceptedShifts(currentUserId: String, lastDocument: DocumentSnapshot? = nil, limit: Int = 20) async throws -> MyShiftsResult {
//        var query = db.collection("shifts")
//            .whereField("acceptedBy.userId", isEqualTo: currentUserId)
//            .order(by: "date", descending: true)
//            .limit(to: limit)
//        
//        if let lastDocument = lastDocument {
//            query = query.start(afterDocument: lastDocument)
//        }
//        
//        let snapshot = try await query.getDocuments()
//        let shifts = try snapshot.documents.compactMap { document in
//            var shift = try document.data(as: Shift.self)
//            shift.status = "taken"
//            return shift
//        }
//        
//        return MyShiftsResult(
//            shifts: shifts,
//            lastDocument: snapshot.documents.last
//        )
//    }
//    
//    func updateShift(_ shift: Shift) async throws {
//        let shiftData: [String: Any] = [
//            "land": shift.land,
//            "location": shift.location,
//            "date": shift.date,
//            "duration": shift.duration,
//        ]
//        
//        try await shiftDocument(id: shift.id).updateData(shiftData)
//    }
//}
//
//struct MyShiftsResult {
//    let shifts: [Shift]
//    let lastDocument: DocumentSnapshot?
//}
