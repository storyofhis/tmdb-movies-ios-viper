import SwiftUI
import Observation

@Observable
final class MovieListPresenter {

    /// How many rows before the end of the list the next page starts loading.
    static let prefetchThreshold = 5

    let genre: Genre

    private(set) var movies: [Movie] = []
    private(set) var state: LoadState = .idle
    private(set) var isLoadingMore = false
    /// Set when loading a subsequent page fails; shown inline in the list footer.
    private(set) var loadMoreError: String?
    /// Set when a pull-to-refresh fails while movies are already on screen.
    var alertMessage: String?

    var hasMorePages: Bool { pagination.hasMore }

    private var pagination = Pagination()
    /// Incremented on every reload so stale "load more" responses are discarded.
    private var generation = 0

    private let interactor: MovieListInteracting
    private let router: MovieListRouting

    init(genre: Genre, interactor: MovieListInteracting, router: MovieListRouting) {
        self.genre = genre
        self.interactor = interactor
        self.router = router
    }

    func loadIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    /// Loads (or reloads) the first page.
    func reload() async {
        generation += 1
        let currentGeneration = generation

        if movies.isEmpty {
            state = .loading
        }
        loadMoreError = nil

        do {
            let page = try await interactor.fetchMovies(genreID: genre.id, page: 1)
            guard currentGeneration == generation else { return }

            pagination.reset()
            pagination.update(page: page.page, totalPages: page.totalPages)
            movies = []
            append(page.results)
            state = movies.isEmpty ? .empty : .loaded
        } catch {
            guard currentGeneration == generation else { return }
            handleReloadError(error)
        }
    }

    /// Called as rows appear; triggers the next page near the end of the list.
    func loadMoreIfNeeded(currentItem movie: Movie) async {
        guard let index = movies.firstIndex(where: { $0.id == movie.id }),
              index >= movies.count - Self.prefetchThreshold else { return }
        await loadMore()
    }

    func loadMore() async {
        guard state == .loaded, pagination.hasMore, !isLoadingMore, loadMoreError == nil else { return }

        let currentGeneration = generation
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let page = try await interactor.fetchMovies(genreID: genre.id, page: pagination.nextPage)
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

    func movieDetailView(for movie: Movie) -> AnyView {
        router.makeMovieDetailView(for: movie)
    }

    /// Appends movies, skipping IDs already shown (TMDB pages can overlap).
    private func append(_ newMovies: [Movie]) {
        var seen = Set(movies.map(\.id))
        movies += newMovies.filter { seen.insert($0.id).inserted }
    }

    private func handleReloadError(_ error: Error) {
        if error.isCancellation {
            if movies.isEmpty { state = .idle }
            return
        }

        let message = APIError.message(for: error)
        if movies.isEmpty {
            state = .failed(message)
        } else {
            alertMessage = message
        }
    }
}
