import Foundation


struct Land: Identifiable, Codable, Equatable, Hashable {
    
    let id: String
    var locations: [String]?
    
    
    init(
        id: String,
        locations: [String]? = nil
    ) {
        self.id = id
        self.locations = locations
    }
    
    enum CodingKeys: String, CodingKey {
        case id, locations
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.locations = try container.decodeIfPresent([String].self, forKey: .locations)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encodeIfPresent(self.locations, forKey: .locations)
    }
    
    
    static func == (lhs: Land, rhs: Land) -> Bool {
        return lhs.id == rhs.id
    }
}
