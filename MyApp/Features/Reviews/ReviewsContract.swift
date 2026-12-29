import Foundation

// VIPER contract for the Reviews module. Entity: `Review`.
// The module has no outgoing navigation, so there is no routing protocol.

protocol ReviewsInteracting {
    func fetchReviews(movieID: Int, page: Int) async throws -> PagedResponse<Review>
}
