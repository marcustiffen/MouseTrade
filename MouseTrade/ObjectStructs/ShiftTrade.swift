import Foundation


struct ShiftTrade: Codable, Identifiable, Equatable {
    var id: String
    var shiftOffered: String
    var shiftRequested: String
    var fromUserId: String
    var toUserId: String
    var status: String
//    var userWhoAcceptedTrade: String?
    var createdAt: Date
    
    
    init(
        id: String = UUID().uuidString,
        shiftOffered: String,
        shiftRequested: String,
        fromUserId: String,
        toUserId: String,
        status: String,
//        userWhoAcceptedTrade: String? = nil,
        createdAt: Date
    ) {
        self.id = id
        self.shiftOffered = shiftOffered
        self.shiftRequested = shiftRequested
        self.fromUserId = fromUserId
        self.toUserId = toUserId
        self.status = status
//        self.userWhoAcceptedTrade = userWhoAcceptedTrade
        self.createdAt = createdAt
    }
    
    
    enum CodingKeys: String, CodingKey {
        case id, shiftOffered, shiftRequested, fromUserId, toUserId, status/*, userWhoAcceptedTrade*/, createdAt
    }
    
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.shiftOffered = try container.decode(String.self, forKey: .shiftOffered)
        self.shiftRequested = try container.decode(String.self, forKey: .shiftRequested)
        self.fromUserId = try container.decode(String.self, forKey: .fromUserId)
        self.toUserId = try container.decode(String.self, forKey: .toUserId)
        self.status = try container.decode(String.self, forKey: .status)
//        self.userWhoAcceptedTrade = try container.decodeIfPresent(String.self, forKey: .userWhoAcceptedTrade)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.shiftOffered, forKey: .shiftOffered)
        try container.encode(self.shiftRequested, forKey: .shiftRequested)
        try container.encode(self.fromUserId, forKey: .fromUserId)
        try container.encode(self.toUserId, forKey: .toUserId)
        try container.encode(self.status, forKey: .status)
//        try container.encodeIfPresent(self.userWhoAcceptedTrade, forKey: .userWhoAcceptedTrade)
        try container.encode(self.createdAt, forKey: .createdAt)
    }
    
    static func == (lhs: ShiftTrade, rhs: ShiftTrade) -> Bool {
        return lhs.id == rhs.id
    }
}
