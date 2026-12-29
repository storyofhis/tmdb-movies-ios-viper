import Foundation

/// Tracks page progress for endless-scrolling lists.
nonisolated struct Pagination: Equatable, Sendable {

    /// TMDB rejects `page` values above 500, regardless of `total_pages`.
    static let maxPages = 500

    private(set) var currentPage = 0
    private(set) var totalPages = 1

    var hasMore: Bool { currentPage < totalPages }
    var nextPage: Int { currentPage + 1 }

    mutating func update(page: Int, totalPages: Int) {
        currentPage = page
        self.totalPages = min(totalPages, Self.maxPages)
    }

    mutating func reset() {
        self = Pagination()
    }
}
