import Foundation

/// Summary of a movie as returned by `/discover/movie`.
nonisolated struct Movie: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double?
    let voteCount: Int?

    var posterURL: URL? { TMDBImage.url(path: posterPath, size: .w342) }

    /// The four-digit year from `releaseDate` ("2024-05-01" → "2024"), if present.
    var releaseYear: String? {
        guard let releaseDate, releaseDate.count >= 4 else { return nil }
        return String(releaseDate.prefix(4))
    }
}
