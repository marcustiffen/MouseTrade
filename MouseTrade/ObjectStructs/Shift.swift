import Foundation


//struct Shift: Codable, Identifiable, Equatable {
//    var id: String // person who posted the shift
//    var userName: String
//    var hubId: String
//    var land: Land
//    var location: String
//    var date: Date
//    var status: String// could be “available”, "accepted", "rejected"
//    var createdAt: Date
//    var acceptedBy: DBUser?
//    
//    init(
//        id: String, // person who posted the shift
//        userName: String,
//        hubId: String,
//        land: Land,
//        location: String,
//        date: Date,
//        status: String,// could be “available”, "accepted", "rejected"
//        createdAt: Date,
//        acceptedBy: DBUser? = nil
//    ) {
//        self.id = id
//        self.userName = userName
//        self.hubId = hubId
//        self.land = land
//        self.location = location
//        self.date = date
//        self.status = status
//        self.createdAt = createdAt
//        self.acceptedBy = acceptedBy
//    }
//    
//    enum CodingKeys: String, CodingKey {
//        case id, userName, hubId, land, location, date, status, createdAt, acceptedBy
//    }
//    
//    init(from decoder: any Decoder) throws {
//        let container = try decoder.container(keyedBy: CodingKeys.self)
//        self.id = try container.decode(String.self, forKey: .id)
//        self.userName = try container.decode(String.self, forKey: .userName)
//        self.hubId = try container.decode(String.self, forKey: .hubId)
//        self.land = try container.decode(Land.self, forKey: .land)
//        self.location = try container.decode(String.self, forKey: .location)
//        self.date = try container.decode(Date.self, forKey: .date)
//        self.status = try container.decode(String.self, forKey: .status)
//        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
//        self.acceptedBy = try container.decodeIfPresent(DBUser.self, forKey: .acceptedBy)
//    }
//    
//    func encode(to encoder: any Encoder) throws {
//        var container = encoder.container(keyedBy: CodingKeys.self)
//        try container.encode(self.id, forKey: .id)
//        try container.encode(self.userName, forKey: .userName)
//        try container.encode(self.hubId, forKey: .hubId)
//        try container.encode(self.land, forKey: .land)
//        try container.encode(self.location, forKey: .location)
//        try container.encode(self.date, forKey: .date)
//        try container.encode(self.status, forKey: .status)
//        try container.encode(self.createdAt, forKey: .createdAt)
//        try container.encodeIfPresent(self.acceptedBy, forKey: .acceptedBy)
//    }
//    
//    
//    static func == (lhs: Shift, rhs: Shift) -> Bool {
//        return lhs.id == rhs.id
//    }
//}



struct Shift: Codable, Identifiable, Equatable {
    var id: String // This will be the shift document ID in Firestore
    var userId: String // person who posted the shift
    var userName: String
    var hubId: String
    var land: String // Store as string to match Firebase structure
    var location: String
    var date: Date
    var duration: Double
    var status: String // could be "available", "accepted", "rejected"
    var createdAt: Date
    var userWhoAcceptedTrade: String?
    var acceptedBy: AcceptedByUser?
    
    init(
        id: String = UUID().uuidString, // Generate shift ID
        userId: String, // person who posted the shift
        userName: String,
        hubId: String,
        land: String, // Accept Land object but store as string
        location: String,
        date: Date,
        duration: Double = 0,
        status: String = "available",
        createdAt: Date = Date(),
        userWhoAcceptedTrade: String? = nil,
        acceptedBy: AcceptedByUser? = nil
    ) {
        self.id = id
        self.userId = userId
        self.userName = userName
        self.hubId = hubId
        self.land = land // Store the land ID as string
        self.location = location
        self.date = date
        self.duration = duration
        self.status = status
        self.createdAt = createdAt
        self.userWhoAcceptedTrade = userWhoAcceptedTrade
        self.acceptedBy = acceptedBy
    }
    
    enum CodingKeys: String, CodingKey {
        case id, userId, userName, hubId, land, location, date, duration, status, createdAt, userWhoAcceptedTrade, acceptedBy
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.userId = try container.decode(String.self, forKey: .userId)
        self.userName = try container.decode(String.self, forKey: .userName)
        self.hubId = try container.decode(String.self, forKey: .hubId)
        self.land = try container.decode(String.self, forKey: .land)
        self.location = try container.decode(String.self, forKey: .location)
        self.date = try container.decode(Date.self, forKey: .date)
        self.duration = try container.decode(Double.self, forKey: .duration)
        self.status = try container.decode(String.self, forKey: .status)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.userWhoAcceptedTrade = try container.decodeIfPresent(String.self, forKey: .userWhoAcceptedTrade)
        self.acceptedBy = try container.decodeIfPresent(AcceptedByUser.self, forKey: .acceptedBy)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.userId, forKey: .userId)
        try container.encode(self.userName, forKey: .userName)
        try container.encode(self.hubId, forKey: .hubId)
        try container.encode(self.land, forKey: .land)
        try container.encode(self.location, forKey: .location)
        try container.encode(self.date, forKey: .date)
        try container.encode(self.duration, forKey: .duration)
        try container.encode(self.status, forKey: .status)
        try container.encode(self.createdAt, forKey: .createdAt)
        try container.encodeIfPresent(self.userWhoAcceptedTrade, forKey: .userWhoAcceptedTrade)
        try container.encodeIfPresent(self.acceptedBy, forKey: .acceptedBy)
    }
    
    static func == (lhs: Shift, rhs: Shift) -> Bool {
        return lhs.id == rhs.id
    }
}

// Separate struct for the acceptedBy field to match your Firebase structure
struct AcceptedByUser: Codable {
    let userId: String
    let userName: String
    let hubId: String
    
    init(userId: String, userName: String, hubId: String) {
        self.userId = userId
        self.userName = userName
        self.hubId = hubId
    }
    
    enum CodingKeys: String, CodingKey {
        case userId, userName, hubId
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.userId = try container.decode(String.self, forKey: .userId)
        self.userName = try container.decode(String.self, forKey: .userName)
        self.hubId = try container.decode(String.self, forKey: .hubId)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.userId, forKey: .userId)
        try container.encode(self.userName, forKey: .userName)
        try container.encode(self.hubId, forKey: .hubId)
    }
}
