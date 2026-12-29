import Foundation
import Observation

@Observable
final class ReviewsPresenter {

    static let prefetchThreshold = 3

    let route: ReviewsRoute

    private(set) var reviews: [Review] = []
    private(set) var state: LoadState = .idle
    private(set) var isLoadingMore = false
    private(set) var loadMoreError: String?
    var alertMessage: String?

    var hasMorePages: Bool { pagination.hasMore }

    private var pagination = Pagination()
    private var generation = 0

    private let interactor: ReviewsInteracting

    init(route: ReviewsRoute, interactor: ReviewsInteracting) {
        self.route = route
        self.interactor = interactor
    }

    func loadIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    func reload() async {
        generation += 1
        let currentGeneration = generation

        if reviews.isEmpty {
            state = .loading
        }
        loadMoreError = nil

        do {
            let page = try await interactor.fetchReviews(movieID: route.movieID, page: 1)
            guard currentGeneration == generation else { return }

            pagination.reset()
            pagination.update(page: page.page, totalPages: page.totalPages)
            reviews = []
            append(page.results)
            state = reviews.isEmpty ? .empty : .loaded
        } catch {
            guard currentGeneration == generation else { return }
            handleReloadError(error)
        }
    }

    func loadMoreIfNeeded(currentItem review: Review) async {
        guard let index = reviews.firstIndex(where: { $0.id == review.id }),
              index >= reviews.count - Self.prefetchThreshold else { return }
        await loadMore()
    }

    func loadMore() async {
        guard state == .loaded, pagination.hasMore, !isLoadingMore, loadMoreError == nil else { return }

        let currentGeneration = generation
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let page = try await interactor.fetchReviews(movieID: route.movieID, page: pagination.nextPage)
            guard currentGeneration == generation else { return }

            pagination.update(page: page.page, totalPages: page.totalPages)
            append(page.results)
        } catch {
            guard currentGeneration == generation, !error.isCancellation else { return }
            loadMoreError = APIError.message(for: error)
        }
    }

    func retryLoadMore() async {
        loadMoreError = nil
        await loadMore()
    }

    private func append(_ newReviews: [Review]) {
        var seen = Set(reviews.map(\.id))
        reviews += newReviews.filter { seen.insert($0.id).inserted }
    }

    private func handleReloadError(_ error: Error) {
        if error.isCancellation {
            if reviews.isEmpty { state = .idle }
            return
        }

        let message = APIError.message(for: error)
        if reviews.isEmpty {
            state = .failed(message)
        } else {
            alertMessage = message
        }
    }
}
