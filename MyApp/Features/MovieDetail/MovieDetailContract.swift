import SwiftUI

// VIPER contract for the MovieDetail module. Entities: `MovieDetail`, `Video`.

protocol MovieDetailInteracting {
    func fetchMovieDetail(id: Int) async throws -> MovieDetail
    /// The best YouTube trailer for the movie, or `nil` when none exists.
    func fetchTrailer(movieID: Int) async throws -> Video?
}

protocol MovieDetailRouting {
    func makeReviewsView(for route: ReviewsRoute) -> AnyView
    func makeTrailerView(for video: Video) -> AnyView
}

/// Navigation value for pushing the Reviews module.
nonisolated struct ReviewsRoute: Hashable, Sendable {
    let movieID: Int
    let movieTitle: String
}
