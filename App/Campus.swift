import Foundation

/// 東山キャンパスの建物・施設と教室名のルール (App/campus.json). A room maps to a building only through a listed rule.
struct Campus: Decodable {
    struct Building: Decodable, Identifiable {
        let id: String
        let name: String
        /// Grid cell on the university's printed campus map, e.g. "C3".
        let grid: String?
        let latitude: Double?
        let longitude: Double?
        /// Other names people search for, e.g. コモネ and Common Nexus for "Common Nexus (ComoNe)".
        let aliases: [String]?
    }

    struct RoomRule: Decodable {
        let prefix: String
        /// The id of the building in `places`.
        let building: String
    }

    let rooms: [RoomRule]
    /// Every building and facility on the university's campus map (and any building a room rule needs).
    let places: [Building]

    static let bundled: Campus = {
        guard let url = Bundle.main.url(forResource: "campus", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let campus = try? JSONDecoder().decode(Campus.self, from: data) else {
            assertionFailure("campus.json is missing or invalid")
            return Campus(rooms: [], places: [])
        }
        return campus
    }()

    /// The building whose rule has the longest prefix of the typed room; nil when no rule matches.
    func building(forRoom room: String) -> Building? {
        let key = Self.normalized(room)
        guard let rule = rooms.filter({ key.hasPrefix(Self.normalized($0.prefix)) })
            .max(by: { $0.prefix.count < $1.prefix.count }) else { return nil }
        return places.first { $0.id == rule.building }
    }

    /// Places on the map whose name or alias contains the query: exact matches first, then prefixes, then the rest
    /// in map order. A room code with a digit ("IB015", "工232") puts its building first.
    func places(matching query: String) -> [Building] {
        let key = Self.searchKey(query)
        guard !key.isEmpty else { return [] }
        var exact: [Building] = [], prefix: [Building] = [], other: [Building] = []
        for place in places where place.latitude != nil && place.longitude != nil {
            let names = ([place.name] + (place.aliases ?? [])).map(Self.searchKey)
            if names.contains(key) {
                exact.append(place)
            } else if names.contains(where: { $0.hasPrefix(key) }) {
                prefix.append(place)
            } else if names.contains(where: { $0.contains(key) }) {
                other.append(place)
            }
        }
        var results = exact + prefix + other
        if key.contains(where: \.isNumber), let building = building(forRoom: query),
           building.latitude != nil && building.longitude != nil {
            results.removeAll { $0.id == building.id }
            results.insert(building, at: 0)
        }
        return results
    }

    /// Search form: also folds hiragana into katakana and drops punctuation, so こもね, コモネ and
    /// "Common Nexus" find "Common Nexus (ComoNe)" through its aliases.
    static func searchKey(_ text: String) -> String {
        let key = normalized(text)
        return (key.applyingTransform(.hiraganaToKatakana, reverse: false) ?? key).filter { $0.isLetter || $0.isNumber }
    }

    /// Full-width to half-width (NFKC), upper case, no spaces: "ｉｂ ０１５" → "IB015".
    static func normalized(_ room: String) -> String {
        room.precomposedStringWithCompatibilityMapping.uppercased().filter { !$0.isWhitespace }
    }
}
