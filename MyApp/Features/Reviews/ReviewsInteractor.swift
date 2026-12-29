import Foundation

final class ReviewsInteractor: ReviewsInteracting {

    private let api: APIClientProtocol

    init(api: APIClientProtocol) {
        self.api = api
    }

    func fetchReviews(movieID: Int, page: Int) async throws -> PagedResponse<Review> {
        try await api.execute(GetMovieReviewsRequest(movieID: movieID, page: page))
    }
}
