import Foundation


struct DBUser: Codable, Equatable {
    
    let uid: String
    
    var fcmToken: String?
    
    var name: String?
    var email: String?
    var selectedLand: Land?
    var hubId: String?
    
    
    init(
        auth: AuthDataResultModel,
        selectedLand: Land? = nil,
        hubId: String? = nil
    ) {
        self.fcmToken = nil
        self.uid = auth.uid
        self.name = auth.name
        self.email = auth.email
        self.selectedLand = selectedLand
        self.hubId = hubId
    }
    
    init(
        uid: String,
        fcmToken: String? = nil,
        name: String? = nil,
        email: String? = nil,
        selectedLand: Land? = nil,
        hubId: String? = nil
    ) {
        self.fcmToken = fcmToken
        self.uid = uid
        self.name = name
        self.email = email
        self.selectedLand = selectedLand
        self.hubId = hubId
    }
    
    enum CodingKeys: String, CodingKey {
        case uid, fcmToken, name, email, selectedLand, hubId
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.uid = try container.decode(String.self, forKey: .uid)
        self.fcmToken = try container.decodeIfPresent(String.self, forKey: .fcmToken)
        self.name = try container.decodeIfPresent(String.self, forKey: .name)
        self.email = try container.decodeIfPresent(String.self, forKey: .email)
        self.selectedLand = try container.decodeIfPresent(Land.self, forKey: .selectedLand)
        self.hubId = try container.decodeIfPresent(String.self, forKey: .hubId)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.uid, forKey: .uid)
        try container.encodeIfPresent(self.fcmToken, forKey: .fcmToken)
        try container.encodeIfPresent(self.name, forKey: .name)
        try container.encodeIfPresent(self.email, forKey: .email)
        try container.encodeIfPresent(self.selectedLand, forKey: .selectedLand)
        try container.encodeIfPresent(self.hubId, forKey: .hubId)
    }
    
    
    static func == (lhs: DBUser, rhs: DBUser) -> Bool {
        return lhs.uid == rhs.uid
    }
}
