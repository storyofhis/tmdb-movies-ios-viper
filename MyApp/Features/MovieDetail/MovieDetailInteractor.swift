import Foundation

final class MovieDetailInteractor: MovieDetailInteracting {

    private let api: APIClientProtocol

    init(api: APIClientProtocol) {
        self.api = api
    }

    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        try await api.execute(GetMovieDetailRequest(movieID: id))
    }

    func fetchTrailer(movieID: Int) async throws -> Video? {
        let videos = try await api.execute(GetMovieVideosRequest(movieID: movieID)).results
        return Self.preferredTrailer(from: videos)
    }

    /// Picks the most relevant YouTube video: official trailer → any trailer → teaser → any YouTube video.
    static func preferredTrailer(from videos: [Video]) -> Video? {
        let youTubeVideos = videos.filter { $0.youtubeURL != nil }
        return youTubeVideos.first { $0.type == "Trailer" && $0.official == true }
            ?? youTubeVideos.first { $0.type == "Trailer" }
            ?? youTubeVideos.first { $0.type == "Teaser" }
            ?? youTubeVideos.first
    }
}
