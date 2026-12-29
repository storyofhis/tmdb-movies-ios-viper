import Foundation

/// A video (trailer, teaser, clip…) as returned by `/movie/{id}/videos`.
nonisolated struct Video: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let key: String
    let name: String
    let site: String
    let type: String
    let official: Bool?

    var isYouTube: Bool { site.caseInsensitiveCompare("YouTube") == .orderedSame }

    var youtubeURL: URL? {
        guard isYouTube, !key.isEmpty else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(key)")
    }
}

nonisolated struct VideoListResponse: Decodable, Sendable {
    let results: [Video]
}
