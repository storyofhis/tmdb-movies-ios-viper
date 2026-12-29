import Foundation

nonisolated struct Genre: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
}

nonisolated struct GenreListResponse: Decodable, Sendable {
    let genres: [Genre]
}
