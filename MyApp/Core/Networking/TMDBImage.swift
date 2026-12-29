import Foundation

/// Builds TMDB image URLs (https://developer.themoviedb.org/docs/image-basics).
nonisolated enum TMDBImage {

    enum Size: String {
        case w185
        case w342
        case w500
        case w780
        case original
    }

    static let baseURL = "https://image.tmdb.org/t/p/"

    static func url(path: String?, size: Size) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        return URL(string: baseURL + size.rawValue + path)
    }
}
