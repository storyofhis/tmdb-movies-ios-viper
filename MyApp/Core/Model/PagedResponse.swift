import Foundation

/// TMDB's standard paginated envelope (`page`, `results`, `total_pages`, `total_results`).
nonisolated struct PagedResponse<Item: Decodable & Sendable>: Decodable, Sendable {
    let page: Int
    let results: [Item]
    let totalPages: Int
    let totalResults: Int
}
