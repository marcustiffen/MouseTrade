//import Combine
//import CoreLocation
//import Foundation
//import FirebaseFirestore
//import FirebaseAuth
//
//// MARK: - Data Structures for Pair Tracking
//
//struct ShiftTradePair: Hashable, Codable {
//    let shiftOffered: String
//    let shiftRequested: String
//    let fromUserId: String
//    let toUserId: String
//    
//    init(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) {
//        self.shiftOffered = shiftOffered
//        self.shiftRequested = shiftRequested
//        self.fromUserId = fromUserId
//        self.toUserId = toUserId
//    }
//    
//    // Create reverse pair for bidirectional checking
//    var reversePair: ShiftTradePair {
//        return ShiftTradePair(
//            shiftOffered: shiftRequested,
//            shiftRequested: shiftOffered,
//            fromUserId: toUserId,
//            toUserId: fromUserId
//        )
//    }
//}
//
//enum ShiftTradeValidationError: LocalizedError {
//    case duplicatePairRequest
//    case shiftsNotInSameWeek
//    case invalidTradeRequest
//    case userNotFound
//    case shiftNotFound
//    
//    var errorDescription: String? {
//        switch self {
//        case .duplicatePairRequest:
//            return "A trade request for this specific shift pairing already exists."
//        case .shiftsNotInSameWeek:
//            return "Trades must be within the same week (Sunday–Saturday)."
//        case .invalidTradeRequest:
//            return "Invalid trade request parameters."
//        case .userNotFound:
//            return "User not found."
//        case .shiftNotFound:
//            return "Shift not found."
//        }
//    }
//}
//
//class ShiftTradeManager: ObservableObject {
//    
//    private let db = Firestore.firestore()
//    static let shared = ShiftTradeManager()
//    
//    // Client-side cache for pending pairs
//    @Published private var pendingPairs = Set<ShiftTradePair>()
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
//    private var shiftTradesListener: ListenerRegistration?
//    private let shiftTradesCollection = Firestore.firestore().collection("shiftTrades")
//    
//    private func shiftTradeDocument(id: String) -> DocumentReference {
//        shiftTradesCollection.document(id)
//    }
//    
//    // MARK: - Week Validation Utilities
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
//    // MARK: - Pair Management
//    
//    /// Check if a specific shift pair is currently pending
//    func isPairPending(_ pair: ShiftTradePair) -> Bool {
//        return pendingPairs.contains(pair) || pendingPairs.contains(pair.reversePair)
//    }
//    
//    /// Check if a specific shift pair is available for trading
//    func isPairAvailableForTrading(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) -> Bool {
//        let pair = ShiftTradePair(
//            shiftOffered: shiftOffered,
//            shiftRequested: shiftRequested,
//            fromUserId: fromUserId,
//            toUserId: toUserId
//        )
//        
//        return !isPairPending(pair)
//    }
//    
//    /// Mark a pair as pending (client-side)
//    private func markPairAsPending(_ pair: ShiftTradePair) {
//        pendingPairs.insert(pair)
//    }
//    
//    /// Remove a pair from pending status (client-side)
//    private func removePairFromPending(_ pair: ShiftTradePair) {
//        pendingPairs.remove(pair)
//        pendingPairs.remove(pair.reversePair)
//    }
//    
//    /// Load all pending pairs from Firestore on app launch
//    func loadPendingPairs() async throws {
//        let pendingTrades = try await shiftTradesCollection
//            .whereField("status", isEqualTo: "pending")
//            .getDocuments(as: ShiftTrade.self)
//        
//        var pairs = Set<ShiftTradePair>()
//        for trade in pendingTrades {
//            let pair = ShiftTradePair(
//                shiftOffered: trade.shiftOffered,
//                shiftRequested: trade.shiftRequested,
//                fromUserId: trade.fromUserId,
//                toUserId: trade.toUserId
//            )
//            pairs.insert(pair)
//        }
//        
//        await MainActor.run {
//            self.pendingPairs = pairs
//        }
//    }
//    
//    // MARK: - Enhanced Trade Creation with Validation
//    
//    /// Enhanced create method with comprehensive validation
//    func createNewShiftTrade(shiftTrade: ShiftTrade, offeredShift: Shift, requestedShift: Shift) async throws {
//        
//        // 1. Validate same week requirement
//        if !Self.areShiftsInSameWeek(offeredShift, requestedShift) {
//            throw ShiftTradeValidationError.shiftsNotInSameWeek
//        }
//        
//        // 2. Create pair for checking
//        let pair = ShiftTradePair(
//            shiftOffered: shiftTrade.shiftOffered,
//            shiftRequested: shiftTrade.shiftRequested,
//            fromUserId: shiftTrade.fromUserId,
//            toUserId: shiftTrade.toUserId
//        )
//        
//        // 3. Check if pair is already pending (client-side first)
//        if isPairPending(pair) {
//            throw ShiftTradeValidationError.duplicatePairRequest
//        }
//        
//        // 4. Double-check with server for race conditions
//        let serverDuplicateExists = try await checkExistingTradeRequest(
//            shiftOffered: shiftTrade.shiftOffered,
//            shiftRequested: shiftTrade.shiftRequested,
//            fromUserId: shiftTrade.fromUserId,
//            toUserId: shiftTrade.toUserId
//        )
//        
//        if serverDuplicateExists {
//            // Update our client cache if we missed this
//            await MainActor.run {
//                markPairAsPending(pair)
//            }
//            throw ShiftTradeValidationError.duplicatePairRequest
//        }
//        
//        // 5. Mark as pending locally first for immediate UI update
//        await MainActor.run {
//            markPairAsPending(pair)
//        }
//        
//        do {
//            // 6. Create the trade request
//            try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
//        } catch {
//            // 7. If creation fails, remove from pending
//            await MainActor.run {
//                removePairFromPending(pair)
//            }
//            throw error
//        }
//    }
//    
//    /// Update trade status and manage pair state
//    func updateShiftTradeStatus(_ shiftTradeId: String, newStatus: String) async throws {
//        // Get the trade first
//        guard let trade = try await getShiftTrade(id: shiftTradeId) else {
//            throw ShiftTradeValidationError.invalidTradeRequest
//        }
//        
//        let pair = ShiftTradePair(
//            shiftOffered: trade.shiftOffered,
//            shiftRequested: trade.shiftRequested,
//            fromUserId: trade.fromUserId,
//            toUserId: trade.toUserId
//        )
//        
//        // Update status
//        try await shiftTradeDocument(id: shiftTradeId).updateData(["status": newStatus])
//        
//        // Manage pair state based on new status
//        await MainActor.run {
//            switch newStatus {
//            case "accepted", "completed":
//                // Keep in pending until fully processed
//                break
//            case "declined", "cancelled":
//                // Remove from pending to allow new requests
//                removePairFromPending(pair)
//            case "pending":
//                // Add to pending
//                markPairAsPending(pair)
//            default:
//                break
//            }
//        }
//    }
//    
//    // MARK: - Filtering Methods for UI
//    
//    /// Get available shifts for trading with a specific shift, filtering out pending pairs
//    func getAvailableShiftsForTradingWith(
//        targetShift: Shift,
//        userShifts: [Shift],
//        userId: String
//    ) async throws -> [Shift] {
//        
//        // First get shifts that aren't individually locked
//        let individuallyAvailableShifts = try await getAvailableShiftsForTrading(
//            userShifts: userShifts,
//            userId: userId
//        )
//        
//        // Filter out shifts that would create pending pairs
//        return individuallyAvailableShifts.filter { userShift in
//            isPairAvailableForTrading(
//                shiftOffered: userShift.id,
//                shiftRequested: targetShift.id,
//                fromUserId: userId,
//                toUserId: targetShift.userId
//            ) && Self.areShiftsInSameWeek(userShift, targetShift)
//        }
//    }
//    
//    /// Get all trade options for a user with validation
//    func getValidTradeOptions(
//        availableShifts: [Shift],
//        userShifts: [Shift],
//        userId: String
//    ) -> [(availableShift: Shift, userShifts: [Shift])] {
//        
//        return availableShifts.compactMap { availableShift in
//            let validUserShifts = userShifts.filter { userShift in
//                // Check if pair is available and in same week
//                isPairAvailableForTrading(
//                    shiftOffered: userShift.id,
//                    shiftRequested: availableShift.id,
//                    fromUserId: userId,
//                    toUserId: availableShift.userId
//                ) && Self.areShiftsInSameWeek(userShift, availableShift)
//            }
//            
//            // Only return if there are valid user shifts for this available shift
//            return validUserShifts.isEmpty ? nil : (availableShift, validUserShifts)
//        }
//    }
//    
//    // MARK: - Existing Methods (updated to work with pair management)
//    
//    /// Check if a trade request already exists for the same shift combination
//    func checkExistingTradeRequest(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) async throws -> Bool {
//        // Check for exact match (same direction)
//        let exactMatch = try await shiftTradesCollection
//            .whereField("shiftOffered", isEqualTo: shiftOffered)
//            .whereField("shiftRequested", isEqualTo: shiftRequested)
//            .whereField("fromUserId", isEqualTo: fromUserId)
//            .whereField("toUserId", isEqualTo: toUserId)
//            .whereField("status", in: ["pending", "accepted"])
//            .getDocuments()
//        
//        if !exactMatch.documents.isEmpty {
//            return true
//        }
//        
//        // Check for reverse match
//        let reverseMatch = try await shiftTradesCollection
//            .whereField("shiftOffered", isEqualTo: shiftRequested)
//            .whereField("shiftRequested", isEqualTo: shiftOffered)
//            .whereField("fromUserId", isEqualTo: toUserId)
//            .whereField("toUserId", isEqualTo: fromUserId)
//            .whereField("status", in: ["pending", "accepted"])
//            .getDocuments()
//        
//        return !reverseMatch.documents.isEmpty
//    }
//    
//    func getShiftTrade(id: String) async throws -> ShiftTrade? {
//        try await shiftTradeDocument(id: id).getDocument(as: ShiftTrade.self)
//    }
//    
//    // Keep existing methods for individual shift availability
//    func getTradeRequestsForUser(userId: String) async throws -> [ShiftTrade] {
//        let sentRequests = try await shiftTradesCollection
//            .whereField("fromUserId", isEqualTo: userId)
//            .getDocuments(as: ShiftTrade.self)
//        
//        let receivedRequests = try await shiftTradesCollection
//            .whereField("toUserId", isEqualTo: userId)
//            .getDocuments(as: ShiftTrade.self)
//        
//        return sentRequests + receivedRequests
//    }
//    
//    func getPendingTradeRequestsForShift(shiftId: String) async throws -> [ShiftTrade] {
//        let offeredRequests = try await shiftTradesCollection
//            .whereField("shiftOffered", isEqualTo: shiftId)
//            .whereField("status", isEqualTo: "pending")
//            .getDocuments(as: ShiftTrade.self)
//        
//        let requestedRequests = try await shiftTradesCollection
//            .whereField("shiftRequested", isEqualTo: shiftId)
//            .whereField("status", isEqualTo: "pending")
//            .getDocuments(as: ShiftTrade.self)
//        
//        return offeredRequests + requestedRequests
//    }
//    
//    func getUnavailableShiftIds(for userId: String) async throws -> Set<String> {
//        let offeredTrades = try await shiftTradesCollection
//            .whereField("fromUserId", isEqualTo: userId)
//            .whereField("status", in: ["pending", "accepted"])
//            .getDocuments(as: ShiftTrade.self)
//        
//        let acceptedRequests = try await shiftTradesCollection
//            .whereField("toUserId", isEqualTo: userId)
//            .whereField("status", isEqualTo: "accepted")
//            .getDocuments(as: ShiftTrade.self)
//        
//        var unavailableShiftIds = Set<String>()
//        
//        for trade in offeredTrades {
//            unavailableShiftIds.insert(trade.shiftOffered)
//        }
//        
//        for trade in acceptedRequests {
//            unavailableShiftIds.insert(trade.shiftRequested)
//        }
//        
//        return unavailableShiftIds
//    }
//    
//    func getAvailableShiftsForTrading(userShifts: [Shift], userId: String) async throws -> [Shift] {
//        let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
//        
//        return userShifts.filter { shift in
//            !unavailableShiftIds.contains(shift.id) && shift.status == "available"
//        }
//    }
//    
//    func isShiftAvailableForTrading(shiftId: String, userId: String) async throws -> Bool {
//        let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
//        return !unavailableShiftIds.contains(shiftId)
//    }
//    
//    func getUserTradeActivitySummary(userId: String) async throws -> (pending: Int, accepted: Int, unavailableShifts: Int) {
//        let pendingTrades = try await shiftTradesCollection
//            .whereField("fromUserId", isEqualTo: userId)
//            .whereField("status", isEqualTo: "pending")
//            .getDocuments()
//        
//        let acceptedTrades = try await shiftTradesCollection
//            .whereField("fromUserId", isEqualTo: userId)
//            .whereField("status", isEqualTo: "accepted")
//            .getDocuments()
//        
//        let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
//        
//        return (
//            pending: pendingTrades.documents.count,
//            accepted: acceptedTrades.documents.count,
//            unavailableShifts: unavailableShiftIds.count
//        )
//    }
//    
//    func updateShiftTrade(_ shiftTrade: ShiftTrade) async throws {
//        try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
//    }
//}
//
//
//
//extension ShiftTradeManager {
//    
//    /// Convenience method to validate a trade request before attempting
//    func validateTradeRequest(offeredShift: Shift, requestedShift: Shift, fromUserId: String, toUserId: String) -> ShiftTradeValidationResult {
//        
//        var errors: [ShiftTradeValidationError] = []
//        var warnings: [String] = []
//        
//        // Check same week requirement
//        if !Self.areShiftsInSameWeek(offeredShift, requestedShift) {
//            errors.append(.shiftsNotInSameWeek)
//        }
//        
//        // Check if pair is already pending
//        let pair = ShiftTradePair(
//            shiftOffered: offeredShift.id,
//            shiftRequested: requestedShift.id,
//            fromUserId: fromUserId,
//            toUserId: toUserId
//        )
//        
//        if isPairPending(pair) {
//            errors.append(.duplicatePairRequest)
//        }
//        
//        // Check if shifts are on the same day (warning, not error)
//        let calendar = Calendar.current
//        if calendar.isDate(offeredShift.date, inSameDayAs: requestedShift.date) {
//            warnings.append("Both shifts are on the same day. Ensure this doesn't create scheduling conflicts.")
//        }
//        
//        // Check duration compatibility (warning for significant differences)
//        let durationDiff = abs(offeredShift.duration - requestedShift.duration)
//        if durationDiff > 4 { // More than 4 hours difference
//            warnings.append("Significant duration difference (\(Int(durationDiff))h). Consider if this trade is fair.")
//        }
//        
//        return ShiftTradeValidationResult(
//            isValid: errors.isEmpty,
//            errors: errors,
//            warnings: warnings
//        )
//    }
//    
//    /// Get formatted week range string for display
//    func getWeekRangeString(for date: Date) -> String {
//        let boundaries = Self.getWeekBoundaries(for: date)
//        let formatter = DateFormatter()
//        formatter.dateFormat = "MMM d"
//        
//        let startStr = formatter.string(from: boundaries.start)
//        let endStr = formatter.string(from: boundaries.end)
//        
//        return "\(startStr) - \(endStr)"
//    }
//    
//    /// Get all pending pairs for a specific user (for debugging or user info)
//    func getPendingPairsForUser(_ userId: String) -> [ShiftTradePair] {
//        return Array(pendingPairs).filter { pair in
//            pair.fromUserId == userId || pair.toUserId == userId
//        }
//    }
//    
//    /// Clear all pending pairs (useful for testing or cache refresh)
//    func clearPendingPairsCache() async {
//        await MainActor.run {
//            pendingPairs.removeAll()
//        }
//    }
//}


import Combine
import CoreLocation
import Foundation
import FirebaseFirestore
import FirebaseAuth

// MARK: - Data Structures for Pair Tracking

struct ShiftTradePair: Hashable, Codable {
    let shiftOffered: String
    let shiftRequested: String
    let fromUserId: String
    let toUserId: String
    
    init(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) {
        self.shiftOffered = shiftOffered
        self.shiftRequested = shiftRequested
        self.fromUserId = fromUserId
        self.toUserId = toUserId
    }
    
    // Create reverse pair for bidirectional checking
    var reversePair: ShiftTradePair {
        return ShiftTradePair(
            shiftOffered: shiftRequested,
            shiftRequested: shiftOffered,
            fromUserId: toUserId,
            toUserId: fromUserId
        )
    }
}

enum ShiftTradeValidationError: LocalizedError {
    case duplicatePairRequest
    case shiftsNotInSameWeek
    case invalidTradeRequest
    case userNotFound
    case shiftNotFound
    
    var errorDescription: String? {
        switch self {
        case .duplicatePairRequest:
            return "A trade request for this specific shift pairing already exists."
        case .shiftsNotInSameWeek:
            return "Trades must be within the same week (Sunday–Saturday)."
        case .invalidTradeRequest:
            return "Invalid trade request parameters."
        case .userNotFound:
            return "User not found."
        case .shiftNotFound:
            return "Shift not found."
        }
    }
}

class ShiftTradeManager: ObservableObject {
	
	private let db = Firestore.firestore()
	static let shared = ShiftTradeManager()
	
	// Client-side cache for pending pairs - this is the key change
	@Published private var pendingPairs = Set<ShiftTradePair>()
	
	private let encoder: Firestore.Encoder = {
		let encoder = Firestore.Encoder()
		return encoder
	}()
	
	private let decoder: Firestore.Decoder = {
		let decoder = Firestore.Decoder()
		return decoder
	}()
	
	private var shiftTradesListener: ListenerRegistration?
	private let shiftTradesCollection = Firestore.firestore().collection("shiftTrades")
	
	private func shiftTradeDocument(id: String) -> DocumentReference {
		shiftTradesCollection.document(id)
	}
	
	// MARK: - Holder / Time Validation Helpers
	
	/// Resolve the current holder for a shift: acceptedBy.userId if present, else userId
	func currentHolderUserId(for shift: Shift) -> String {
		return shift.acceptedBy?.userId ?? shift.userId
	}
	
	/// Return true if two shifts overlap in time based on date + duration (hours)
	func shiftsOverlap(_ a: Shift, _ b: Shift) -> Bool {
		let aStart = a.date
		let aEnd = a.date.addingTimeInterval((a.duration) * 3600)
		let bStart = b.date
		let bEnd = b.date.addingTimeInterval((b.duration) * 3600)
		return aStart < bEnd && bStart < aEnd
	}
	
	/// Determine if a user currently holds any other shift that overlaps the candidate window
	/// - Parameters:
	///   - userId: user to check
	///   - candidate: the shift window we want to assign/accept
	///   - excludeShiftIds: shift IDs to ignore (typically the two shifts being swapped)
	func userHasOverlappingHolding(userId: String, candidate: Shift, excludeShiftIds: Set<String> = []) async throws -> Bool {
		let shiftsRef = Firestore.firestore().collection("shifts")
		// Fetch a reasonable window: same calendar day as candidate to limit reads, filter on client
		let startOfDay = Calendar.current.startOfDay(for: candidate.date)
		let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
		let snapshot = try await shiftsRef
			.whereField("date", isGreaterThanOrEqualTo: startOfDay)
			.whereField("date", isLessThan: endOfDay)
			.getDocuments()
		
		let heldShifts: [Shift] = try snapshot.documents.compactMap { doc in
			try doc.data(as: Shift.self)
		}
		// Consider a shift as currently held by user if userId matches current holder resolution
		for s in heldShifts where !excludeShiftIds.contains(s.id) {
			let holderId = currentHolderUserId(for: s)
			if holderId == userId && shiftsOverlap(s, candidate) {
				return true
			}
		}
		return false
	}
	
	// MARK: - Week Validation Utilities
	
	/// Get the Sunday-Saturday week boundaries for a given date
	static func getWeekBoundaries(for date: Date) -> (start: Date, end: Date) {
		let calendar = Calendar.current
		
		// Find the start of the week (Sunday)
		let weekday = calendar.component(.weekday, from: date)
		let daysFromSunday = weekday - 1 // Sunday is 1, so we subtract 1
		
		let startOfWeek = calendar.date(byAdding: .day, value: -daysFromSunday, to: calendar.startOfDay(for: date))!
		let endOfWeek = calendar.date(byAdding: .day, value: 6, to: startOfWeek)!
		let endOfWeekDay = calendar.date(byAdding: .second, value: 86399, to: endOfWeek)! // End of Saturday
		
		return (start: startOfWeek, end: endOfWeekDay)
	}
	
	/// Validate that two shifts are in the same Sunday-Saturday week
	static func areShiftsInSameWeek(_ shift1: Shift, _ shift2: Shift) -> Bool {
		let week1 = getWeekBoundaries(for: shift1.date)
		let week2 = getWeekBoundaries(for: shift2.date)
		
		return week1.start == week2.start
	}
	
	/// Validate that shift dates are in the same week
	static func areDatesInSameWeek(_ date1: Date, _ date2: Date) -> Bool {
		let week1 = getWeekBoundaries(for: date1)
		let week2 = getWeekBoundaries(for: date2)
		
		return week1.start == week2.start
	}
	
	// MARK: - Pair Management
	
	/// Check if a specific shift pair is currently pending
	func isPairPending(_ pair: ShiftTradePair) -> Bool {
		return pendingPairs.contains(pair) || pendingPairs.contains(pair.reversePair)
	}
	
	/// Check if a specific shift pair is available for trading
	func isPairAvailableForTrading(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) -> Bool {
		let pair = ShiftTradePair(
			shiftOffered: shiftOffered,
			shiftRequested: shiftRequested,
			fromUserId: fromUserId,
			toUserId: toUserId
		)
		
		return !isPairPending(pair)
	}
	
	/// Mark a pair as pending (client-side)
	private func markPairAsPending(_ pair: ShiftTradePair) {
		pendingPairs.insert(pair)
	}
	
	/// Remove a pair from pending status (client-side)
	private func removePairFromPending(_ pair: ShiftTradePair) {
		pendingPairs.remove(pair)
		pendingPairs.remove(pair.reversePair)
	}
	
	/// Load all pending pairs from Firestore on app launch
	func loadPendingPairs() async throws {
		let pendingTrades = try await shiftTradesCollection
			.whereField("status", isEqualTo: "pending")
			.getDocuments(as: ShiftTrade.self)
		
		var pairs = Set<ShiftTradePair>()
		for trade in pendingTrades {
			let pair = ShiftTradePair(
				shiftOffered: trade.shiftOffered,
				shiftRequested: trade.shiftRequested,
				fromUserId: trade.fromUserId,
				toUserId: trade.toUserId
			)
			pairs.insert(pair)
		}
		
		await MainActor.run {
			self.pendingPairs = pairs
		}
	}
	
	// MARK: - Enhanced Trade Creation with Validation
	
	/// Enhanced create method with comprehensive validation
	func createNewShiftTrade(shiftTrade: ShiftTrade, offeredShift: Shift, requestedShift: Shift) async throws {
		
		// 1. Validate same week requirement
		if !Self.areShiftsInSameWeek(offeredShift, requestedShift) {
			throw ShiftTradeValidationError.shiftsNotInSameWeek
		}
		
		// 2. Validate current holders and self-accept prevention
		let offeredHolder = currentHolderUserId(for: offeredShift)
		let requestedHolder = currentHolderUserId(for: requestedShift)
		guard shiftTrade.fromUserId == offeredHolder, shiftTrade.toUserId == requestedHolder else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		// Prevent self-accept type trades where a shift appears to be owned and accepted by the same person
		guard offeredHolder != requestedHolder else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		
		// 3. Check if pair is already pending (client-side first)
		let pair = ShiftTradePair(
			shiftOffered: shiftTrade.shiftOffered,
			shiftRequested: shiftTrade.shiftRequested,
			fromUserId: shiftTrade.fromUserId,
			toUserId: shiftTrade.toUserId
		)
		if isPairPending(pair) {
			throw ShiftTradeValidationError.duplicatePairRequest
		}
		
		// 4. Double-check with server for race conditions
		let serverDuplicateExists = try await checkExistingTradeRequest(
			shiftOffered: shiftTrade.shiftOffered,
			shiftRequested: shiftTrade.shiftRequested,
			fromUserId: shiftTrade.fromUserId,
			toUserId: shiftTrade.toUserId
		)
		if serverDuplicateExists {
			await MainActor.run {
				markPairAsPending(pair)
			}
			throw ShiftTradeValidationError.duplicatePairRequest
		}
		
		// 5. Mark as pending locally first for immediate UI update
		await MainActor.run {
			markPairAsPending(pair)
		}
		
		// 6. Create the trade request
		do {
			try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
		} catch {
			await MainActor.run {
				removePairFromPending(pair)
			}
			throw error
		}
	}
	
	/// Update trade status and manage pair state
	func updateShiftTradeStatus(_ shiftTradeId: String, newStatus: String) async throws {
		// Get the trade first
		guard let trade = try await getShiftTrade(id: shiftTradeId) else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		
		let pair = ShiftTradePair(
			shiftOffered: trade.shiftOffered,
			shiftRequested: trade.shiftRequested,
			fromUserId: trade.fromUserId,
			toUserId: trade.toUserId
		)
		
		// If accepting, perform strong validations before writing
		if newStatus == "accepted" {
			guard let offered = try await ShiftManager.shared.getShift(id: trade.shiftOffered),
					let requested = try await ShiftManager.shared.getShift(id: trade.shiftRequested) else {
				throw ShiftTradeValidationError.shiftNotFound
			}
			// Holder checks
			let offeredHolder = currentHolderUserId(for: offered)
			let requestedHolder = currentHolderUserId(for: requested)
			guard trade.fromUserId == offeredHolder, trade.toUserId == requestedHolder else {
				throw ShiftTradeValidationError.invalidTradeRequest
			}
			// Prevent self-accept-like condition
			guard offeredHolder != requestedHolder else {
				throw ShiftTradeValidationError.invalidTradeRequest
			}
			// Overlap checks for both users (exclude the two shifts being swapped)
			let exclude: Set<String> = [offered.id, requested.id]
			if try await userHasOverlappingHolding(userId: trade.fromUserId, candidate: requested, excludeShiftIds: exclude) {
				throw ShiftTradeValidationError.invalidTradeRequest
			}
			if try await userHasOverlappingHolding(userId: trade.toUserId, candidate: offered, excludeShiftIds: exclude) {
				throw ShiftTradeValidationError.invalidTradeRequest
			}
		}
		
		// Update status
		try await shiftTradeDocument(id: shiftTradeId).updateData(["status": newStatus])
		
		// Manage pair state based on new status
		await MainActor.run {
			switch newStatus {
			case "accepted", "completed":
				break
			case "declined", "cancelled":
				removePairFromPending(pair)
			case "pending":
				markPairAsPending(pair)
			default:
				break
			}
		}
	}
	
	// MARK: - User-driven changes of mind
	
	/// Withdraw a pending trade (by the requester) or decline (by the recipient)
	func withdrawOrDeclineTrade(tradeId: String, byUserId: String) async throws {
		guard let trade = try await getShiftTrade(id: tradeId) else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		guard trade.status == "pending" else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		let newStatus = (byUserId == trade.fromUserId) ? "cancelled" : "declined"
		try await updateShiftTradeStatus(tradeId, newStatus: newStatus)
	}
	
	/// Revert an accepted trade before the shift date (requires consent in UI)
	/// This clears acceptedBy on both shifts if they still reflect the trade parties
	func revertAcceptedTrade(tradeId: String, initiatorUserId: String) async throws {
		guard let trade = try await getShiftTrade(id: tradeId) else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		guard trade.status == "accepted" else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		guard let offered = try await ShiftManager.shared.getShift(id: trade.shiftOffered),
				let requested = try await ShiftManager.shared.getShift(id: trade.shiftRequested) else {
			throw ShiftTradeValidationError.shiftNotFound
		}
		// Only allow revert if the shifts still show the parties as current holders across the swap
		let offeredHolder = currentHolderUserId(for: offered)
		let requestedHolder = currentHolderUserId(for: requested)
		// Either party can initiate, but both shifts should reflect the trade outcome (holder swap)
		guard offeredHolder == trade.toUserId || requestedHolder == trade.fromUserId else {
			throw ShiftTradeValidationError.invalidTradeRequest
		}
		// Clear acceptedBy on both if set, and normalize status back to "available" if appropriate
		var updates: [(String, [String: Any])] = []
		if offered.acceptedBy != nil {
			updates.append((offered.id, ["acceptedBy": FieldValue.delete(), "status": "available"]))
		}
		if requested.acceptedBy != nil {
			updates.append((requested.id, ["acceptedBy": FieldValue.delete(), "status": "available"]))
		}
		// Perform writes in a batch for consistency
		let batch = Firestore.firestore().batch()
		for (sid, data) in updates {
			batch.updateData(data, forDocument: Firestore.firestore().collection("shifts").document(sid))
		}
		batch.updateData(["status": "cancelled"], forDocument: shiftTradeDocument(id: trade.id))
		try await batch.commit()
	}
	
	// MARK: - Filtering Methods for UI
	
	/// Get available shifts for trading with a specific shift, filtering ONLY by pair-specific rules
	func getAvailableShiftsForTradingWith(
		targetShift: Shift,
		userShifts: [Shift],
		userId: String
	) async throws -> [Shift] {
		
		// Only filter shifts that meet these specific criteria:
		// 1. Shift must be in "available" status
		// 2. Shift must be in the same week as target shift
		// 3. This specific pair must not already have a pending trade request
		
		return userShifts.filter { userShift in
			// Check basic availability
			guard userShift.status == "available" else { return false }
			
			// Check same week requirement
			guard Self.areShiftsInSameWeek(userShift, targetShift) else { return false }
			
			// Check if this specific pair is available for trading
			return isPairAvailableForTrading(
				shiftOffered: userShift.id,
				shiftRequested: targetShift.id,
				fromUserId: userId,
				toUserId: targetShift.userId
			)
		}
	}
	
	/// Get all trade options for a user with validation
	func getValidTradeOptions(
		availableShifts: [Shift],
		userShifts: [Shift],
		userId: String
	) -> [(availableShift: Shift, userShifts: [Shift])] {
		
		return availableShifts.compactMap { availableShift in
			let validUserShifts = userShifts.filter { userShift in
				// Check basic availability
				guard userShift.status == "available" else { return false }
				
				// Check same week requirement
				guard Self.areShiftsInSameWeek(userShift, availableShift) else { return false }
				
				// Check if this specific pair is available
				return isPairAvailableForTrading(
					shiftOffered: userShift.id,
					shiftRequested: availableShift.id,
					fromUserId: userId,
					toUserId: availableShift.userId
				)
			}
			
			// Only return if there are valid user shifts for this available shift
			return validUserShifts.isEmpty ? nil : (availableShift, validUserShifts)
		}
	}
	
	// MARK: - Legacy Methods (kept for compatibility but should be avoided)
	
	/// This method should be deprecated - it blocks entire shifts rather than pairs
//	@available(*, deprecated, message: "Use getAvailableShiftsForTradingWith instead for pair-specific filtering")
	func getAvailableShiftsForTrading(userShifts: [Shift], userId: String) async throws -> [Shift] {
		let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
		
		return userShifts.filter { shift in
			!unavailableShiftIds.contains(shift.id) && shift.status == "available"
		}
	}
	
	/// This method returns shifts that are completely unavailable (accepted trades)
	/// It should only be used for shifts that are truly unavailable, not for pair-specific blocking
	func getUnavailableShiftIds(for userId: String) async throws -> Set<String> {
		// Only get shifts that are truly unavailable - accepted trades where user received a shift
		let acceptedRequests = try await shiftTradesCollection
			.whereField("toUserId", isEqualTo: userId)
			.whereField("status", isEqualTo: "accepted")
			.getDocuments(as: ShiftTrade.self)
		
		var unavailableShiftIds = Set<String>()
		
		// Only add shifts the user received in accepted trades (they no longer own these)
		for trade in acceptedRequests {
			unavailableShiftIds.insert(trade.shiftRequested)
		}
		
		return unavailableShiftIds
	}
	
	// MARK: - Existing Methods (unchanged)
	
	func checkExistingTradeRequest(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) async throws -> Bool {
		// Check for exact match (same direction)
		let exactMatch = try await shiftTradesCollection
			.whereField("shiftOffered", isEqualTo: shiftOffered)
			.whereField("shiftRequested", isEqualTo: shiftRequested)
			.whereField("fromUserId", isEqualTo: fromUserId)
			.whereField("toUserId", isEqualTo: toUserId)
			.whereField("status", in: ["pending", "accepted"])
			.getDocuments()
		
		if !exactMatch.documents.isEmpty {
			return true
		}
		
		// Check for reverse match
		let reverseMatch = try await shiftTradesCollection
			.whereField("shiftOffered", isEqualTo: shiftRequested)
			.whereField("shiftRequested", isEqualTo: shiftOffered)
			.whereField("fromUserId", isEqualTo: toUserId)
			.whereField("toUserId", isEqualTo: fromUserId)
			.whereField("status", in: ["pending", "accepted"])
			.getDocuments()
		
		return !reverseMatch.documents.isEmpty
	}
	
	func getShiftTrade(id: String) async throws -> ShiftTrade? {
		try await shiftTradeDocument(id: id).getDocument(as: ShiftTrade.self)
	}
	
	func getTradeRequestsForUser(userId: String) async throws -> [ShiftTrade] {
		let sentRequests = try await shiftTradesCollection
			.whereField("fromUserId", isEqualTo: userId)
			.getDocuments(as: ShiftTrade.self)
		
		let receivedRequests = try await shiftTradesCollection
			.whereField("toUserId", isEqualTo: userId)
			.getDocuments(as: ShiftTrade.self)
		
		return sentRequests + receivedRequests
	}
	
	func getPendingTradeRequestsForShift(shiftId: String) async throws -> [ShiftTrade] {
		let offeredRequests = try await shiftTradesCollection
			.whereField("shiftOffered", isEqualTo: shiftId)
			.whereField("status", isEqualTo: "pending")
			.getDocuments(as: ShiftTrade.self)
		
		let requestedRequests = try await shiftTradesCollection
			.whereField("shiftRequested", isEqualTo: shiftId)
			.whereField("status", isEqualTo: "pending")
			.getDocuments(as: ShiftTrade.self)
		
		return offeredRequests + requestedRequests
	}
	
	func isShiftAvailableForTrading(shiftId: String, userId: String) async throws -> Bool {
		let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
		return !unavailableShiftIds.contains(shiftId)
	}
	
	func getUserTradeActivitySummary(userId: String) async throws -> (pending: Int, accepted: Int, unavailableShifts: Int) {
		let pendingTrades = try await shiftTradesCollection
			.whereField("fromUserId", isEqualTo: userId)
			.whereField("status", isEqualTo: "pending")
			.getDocuments()
		
		let acceptedTrades = try await shiftTradesCollection
			.whereField("fromUserId", isEqualTo: userId)
			.whereField("status", isEqualTo: "accepted")
			.getDocuments()
		
		let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
		
		return (
			pending: pendingTrades.documents.count,
			accepted: acceptedTrades.documents.count,
			unavailableShifts: unavailableShiftIds.count
		)
	}
	
	func updateShiftTrade(_ shiftTrade: ShiftTrade) async throws {
		try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
	}
}


//extension ShiftTradeManager {
//    
//    /// Convenience method to validate a trade request before attempting
//    func validateTradeRequest(offeredShift: Shift, requestedShift: Shift, fromUserId: String, toUserId: String) -> ShiftTradeValidationResult {
//        
//        var errors: [ShiftTradeValidationError] = []
//        var warnings: [String] = []
//        
//        // Check same week requirement
//        if !Self.areShiftsInSameWeek(offeredShift, requestedShift) {
//            errors.append(.shiftsNotInSameWeek)
//        }
//        
//        // Check if pair is already pending
//        let pair = ShiftTradePair(
//            shiftOffered: offeredShift.id,
//            shiftRequested: requestedShift.id,
//            fromUserId: fromUserId,
//            toUserId: toUserId
//        )
//        
//        if isPairPending(pair) {
//            errors.append(.duplicatePairRequest)
//        }
//        
//        // Check if shifts are on the same day (warning, not error)
//        let calendar = Calendar.current
//        if calendar.isDate(offeredShift.date, inSameDayAs: requestedShift.date) {
//            warnings.append("Both shifts are on the same day. Ensure this doesn't create scheduling conflicts.")
//        }
//        
//        // Check duration compatibility (warning for significant differences)
//        let durationDiff = abs(offeredShift.duration - requestedShift.duration)
//        if durationDiff > 4 { // More than 4 hours difference
//            warnings.append("Significant duration difference (\(Int(durationDiff))h). Consider if this trade is fair.")
//        }
//        
//        return ShiftTradeValidationResult(
//            isValid: errors.isEmpty,
//            errors: errors,
//            warnings: warnings
//        )
//    }
//    
//    /// Get formatted week range string for display
//    func getWeekRangeString(for date: Date) -> String {
//        let boundaries = Self.getWeekBoundaries(for: date)
//        let formatter = DateFormatter()
//        formatter.dateFormat = "MMM d"
//        
//        let startStr = formatter.string(from: boundaries.start)
//        let endStr = formatter.string(from: boundaries.end)
//        
//        return "\(startStr) - \(endStr)"
//    }
//    
//    /// Get all pending pairs for a specific user (for debugging or user info)
//    func getPendingPairsForUser(_ userId: String) -> [ShiftTradePair] {
//        return Array(pendingPairs).filter { pair in
//            pair.fromUserId == userId || pair.toUserId == userId
//        }
//    }
//    
//    /// Clear all pending pairs (useful for testing or cache refresh)
//    func clearPendingPairsCache() async {
//        await MainActor.run {
//            pendingPairs.removeAll()
//        }
//    }
//}
//
//// MARK: - Supporting Data Structures
//
//struct ShiftTradeValidationResult {
//    let isValid: Bool
//    let errors: [ShiftTradeValidationError]
//    let warnings: [String]
//}
