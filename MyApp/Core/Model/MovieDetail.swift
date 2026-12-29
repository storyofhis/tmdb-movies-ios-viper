import Foundation

/// Primary information about a movie as returned by `/movie/{id}`.
nonisolated struct MovieDetail: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let tagline: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let runtime: Int?
    let voteAverage: Double?
    let voteCount: Int?
    let genres: [Genre]?
    let status: String?
    let originalLanguage: String?

    var posterURL: URL? { TMDBImage.url(path: posterPath, size: .w342) }
    var backdropURL: URL? { TMDBImage.url(path: backdropPath, size: .w780) }

    /// Runtime formatted as "2h 15m", or `nil` when unknown.
    var formattedRuntime: String? {
        guard let runtime, runtime > 0 else { return nil }
        let hours = runtime / 60
        let minutes = runtime % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    var releaseYear: String? {
        guard let releaseDate, releaseDate.count >= 4 else { return nil }
        return String(releaseDate.prefix(4))
    }
}
