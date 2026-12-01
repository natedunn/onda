import Foundation

struct AppRequirements: Decodable, Sendable {
  let minimumOndaIosBuild: String?
}

struct OndaUser: Decodable, Identifiable, Sendable {
  let id: String
  let username: String
  let name: String?
  let image: String?
  let bio: String?
  let isPrivate: Bool
  let email: String?

  enum CodingKeys: String, CodingKey {
    case id = "_id"
    case username, name, image, bio, isPrivate, email
  }
}

struct OndaMyList: Decodable, Identifiable, Sendable {
  let id: String
  let slug: String
  let name: String
  let emoji: String?
  let has: Bool

  enum CodingKeys: String, CodingKey {
    case id = "_id"
    case slug, name, emoji, has
  }
}

struct OndaRecentList: Decodable, Identifiable, Sendable {
  struct Owner: Decodable, Sendable {
    let username: String
  }

  let id: String
  let slug: String
  let name: String
  let emoji: String?
  let description: String?
  let itemCount: Double
  let ranked: Bool
  let owner: Owner

  enum CodingKeys: String, CodingKey {
    case id = "_id"
    case slug, name, emoji, description, itemCount, ranked, owner
  }
}

/// Compares dotted numeric build strings (e.g. "261201.1430" vs "261201.0930").
enum BuildVersion {
  static func isOlder(_ current: String, than minimum: String) -> Bool {
    let a = parts(current)
    let b = parts(minimum)
    let count = max(a.count, b.count)
    for i in 0..<count {
      let lhs = i < a.count ? a[i] : 0
      let rhs = i < b.count ? b[i] : 0
      if lhs != rhs { return lhs < rhs }
    }
    return false
  }

  private static func parts(_ value: String) -> [Int] {
    value.split(separator: ".").map { Int($0) ?? 0 }
  }
}
