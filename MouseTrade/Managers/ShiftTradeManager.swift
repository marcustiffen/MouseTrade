//import Combine
//import CoreLocation
//import Foundation
//import FirebaseFirestore
//import FirebaseAuth
//
//
//class ShiftTradeManager: ObservableObject {
//        
//    private let db = Firestore.firestore()
//    
//    static let shared = ShiftTradeManager()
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
//    
//    private let shiftTradesCollection = Firestore.firestore().collection("shiftTrades")
//    
//    private func shiftTradeDocument(id: String) -> DocumentReference {
//        shiftTradesCollection.document(id)
//    }
//    
//    // Check if a trade request already exists for the same shift combination
//    func checkExistingTradeRequest(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) async throws -> Bool {
//        // Check for exact match (same direction)
//        let exactMatch = try await shiftTradesCollection
//            .whereField("shiftOffered", isEqualTo: shiftOffered)
//            .whereField("shiftRequested", isEqualTo: shiftRequested)
//            .whereField("fromUserId", isEqualTo: fromUserId)
//            .whereField("toUserId", isEqualTo: toUserId)
//            .whereField("status", in: ["pending", "accepted"]) // Only check active trades
//            .getDocuments()
//        
//        if !exactMatch.documents.isEmpty {
//            return true // Exact duplicate found
//        }
//        
//        // Check for reverse match (same shifts but opposite direction)
//        let reverseMatch = try await shiftTradesCollection
//            .whereField("shiftOffered", isEqualTo: shiftRequested)
//            .whereField("shiftRequested", isEqualTo: shiftOffered)
//            .whereField("fromUserId", isEqualTo: toUserId)
//            .whereField("toUserId", isEqualTo: fromUserId)
//            .whereField("status", in: ["pending", "accepted"]) // Only check active trades
//            .getDocuments()
//        
//        return !reverseMatch.documents.isEmpty // Return true if reverse duplicate found
//    }
//    
//    // Enhanced create method with duplicate checking
//    func createNewShiftTrade(shiftTrade: ShiftTrade) async throws {
//        // Check for existing trade request first
//        let duplicateExists = try await checkExistingTradeRequest(
//            shiftOffered: shiftTrade.shiftOffered,
//            shiftRequested: shiftTrade.shiftRequested,
//            fromUserId: shiftTrade.fromUserId,
//            toUserId: shiftTrade.toUserId
//        )
//        
//        if duplicateExists {
//            throw ShiftTradeError.duplicateTradeRequest
//        }
//        
//        try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
//    }
//    
//    func getShiftTrade(id: String) async throws -> ShiftTrade? {
//        try await shiftTradeDocument(id: id).getDocument(as: ShiftTrade.self)
//    }
//    
//    private func getAllShiftTradesQuery() -> Query {
//        shiftTradesCollection
//    }
//    
//    // Get all trade requests for a specific user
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
//    // Get pending trade requests for a specific shift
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
//}
//
//// Custom error types for better error handling
//enum ShiftTradeError: LocalizedError {
//    case duplicateTradeRequest
//    case invalidTradeRequest
//    case userNotFound
//    case shiftNotFound
//    
//    var errorDescription: String? {
//        switch self {
//        case .duplicateTradeRequest:
//            return "A trade request for these shifts already exists."
//        case .invalidTradeRequest:
//            return "Invalid trade request parameters."
//        case .userNotFound:
//            return "User not found."
//        case .shiftNotFound:
//            return "Shift not found."
//        }
//    }
//}


import Combine
import CoreLocation
import Foundation
import FirebaseFirestore
import FirebaseAuth


class ShiftTradeManager: ObservableObject {
        
    private let db = Firestore.firestore()
    
    static let shared = ShiftTradeManager()
    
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
    
    // Check if a trade request already exists for the same shift combination
    func checkExistingTradeRequest(shiftOffered: String, shiftRequested: String, fromUserId: String, toUserId: String) async throws -> Bool {
        // Check for exact match (same direction)
        let exactMatch = try await shiftTradesCollection
            .whereField("shiftOffered", isEqualTo: shiftOffered)
            .whereField("shiftRequested", isEqualTo: shiftRequested)
            .whereField("fromUserId", isEqualTo: fromUserId)
            .whereField("toUserId", isEqualTo: toUserId)
            .whereField("status", in: ["pending", "accepted"]) // Only check active trades
            .getDocuments()
        
        if !exactMatch.documents.isEmpty {
            return true // Exact duplicate found
        }
        
        // Check for reverse match (same shifts but opposite direction)
        let reverseMatch = try await shiftTradesCollection
            .whereField("shiftOffered", isEqualTo: shiftRequested)
            .whereField("shiftRequested", isEqualTo: shiftOffered)
            .whereField("fromUserId", isEqualTo: toUserId)
            .whereField("toUserId", isEqualTo: fromUserId)
            .whereField("status", in: ["pending", "accepted"]) // Only check active trades
            .getDocuments()
        
        return !reverseMatch.documents.isEmpty // Return true if reverse duplicate found
    }
    
    // Enhanced create method with duplicate checking
    func createNewShiftTrade(shiftTrade: ShiftTrade) async throws {
        // Check for existing trade request first
        let duplicateExists = try await checkExistingTradeRequest(
            shiftOffered: shiftTrade.shiftOffered,
            shiftRequested: shiftTrade.shiftRequested,
            fromUserId: shiftTrade.fromUserId,
            toUserId: shiftTrade.toUserId
        )
        
        if duplicateExists {
            throw ShiftTradeError.duplicateTradeRequest
        }
        
        try shiftTradeDocument(id: shiftTrade.id).setData(from: shiftTrade, merge: false)
    }
    
    func getShiftTrade(id: String) async throws -> ShiftTrade? {
        try await shiftTradeDocument(id: id).getDocument(as: ShiftTrade.self)
    }
    
    private func getAllShiftTradesQuery() -> Query {
        shiftTradesCollection
    }
    
    // Get all trade requests for a specific user
    func getTradeRequestsForUser(userId: String) async throws -> [ShiftTrade] {
        let sentRequests = try await shiftTradesCollection
            .whereField("fromUserId", isEqualTo: userId)
            .getDocuments(as: ShiftTrade.self)
        
        let receivedRequests = try await shiftTradesCollection
            .whereField("toUserId", isEqualTo: userId)
            .getDocuments(as: ShiftTrade.self)
        
        return sentRequests + receivedRequests
    }
    
    // Get pending trade requests for a specific shift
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
    
    // Get all shift IDs that a user has already used in pending/accepted trade requests
    func getUnavailableShiftIds(for userId: String) async throws -> Set<String> {
        // Get all trade requests where user is offering a shift (pending or accepted)
        let offeredTrades = try await shiftTradesCollection
            .whereField("fromUserId", isEqualTo: userId)
            .whereField("status", in: ["pending", "accepted"])
            .getDocuments(as: ShiftTrade.self)
        
        // Get all trade requests where user is requesting a shift that was accepted
        // (meaning they can't trade that shift anymore)
        let acceptedRequests = try await shiftTradesCollection
            .whereField("toUserId", isEqualTo: userId)
            .whereField("status", isEqualTo: "accepted")
            .getDocuments(as: ShiftTrade.self)
        
        var unavailableShiftIds = Set<String>()
        
        // Add shifts the user has offered in pending/accepted trades
        for trade in offeredTrades {
            unavailableShiftIds.insert(trade.shiftOffered)
        }
        
        // Add shifts the user received in accepted trades (they no longer own these)
        for trade in acceptedRequests {
            unavailableShiftIds.insert(trade.shiftRequested)
        }
        
        return unavailableShiftIds
    }
    
    // Filter available shifts for trading (excludes shifts already in pending/accepted trades)
    func getAvailableShiftsForTrading(userShifts: [Shift], userId: String) async throws -> [Shift] {
        let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
        
        return userShifts.filter { shift in
            !unavailableShiftIds.contains(shift.id) && shift.status == "available"
        }
    }
    
    // Check if a specific shift is available for trading
    func isShiftAvailableForTrading(shiftId: String, userId: String) async throws -> Bool {
        let unavailableShiftIds = try await getUnavailableShiftIds(for: userId)
        return !unavailableShiftIds.contains(shiftId)
    }
    
    // Get summary of trade activity for a user (useful for debugging or user stats)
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

// Custom error types for better error handling
enum ShiftTradeError: LocalizedError {
    case duplicateTradeRequest
    case invalidTradeRequest
    case userNotFound
    case shiftNotFound
    
    var errorDescription: String? {
        switch self {
        case .duplicateTradeRequest:
            return "A trade request for these shifts already exists."
        case .invalidTradeRequest:
            return "Invalid trade request parameters."
        case .userNotFound:
            return "User not found."
        case .shiftNotFound:
            return "Shift not found."
        }
    }
}
