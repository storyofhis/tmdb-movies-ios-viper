import Foundation

/// A user review as returned by `/movie/{id}/reviews`.
nonisolated struct Review: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let author: String
    let authorDetails: AuthorDetails?
    let content: String
    let createdAt: String?
    let url: String?

    /// `createdAt` parsed from TMDB's ISO 8601 timestamp (e.g. "2017-02-13T23:16:19.538Z").
    var createdDate: Date? {
        guard let createdAt else { return nil }
        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(createdAt) {
            return date
        }
        return try? Date.ISO8601FormatStyle().parse(createdAt)
    }
}

nonisolated struct AuthorDetails: Decodable, Hashable, Sendable {
    let name: String?
    let username: String?
    let avatarPath: String?
    let rating: Double?
}
