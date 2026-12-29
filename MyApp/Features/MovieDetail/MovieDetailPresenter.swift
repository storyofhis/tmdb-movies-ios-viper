import SwiftUI
import Observation

@Observable
final class MovieDetailPresenter {

    /// Summary passed in from the list; used for the title before details load.
    let movie: Movie

    private(set) var detail: MovieDetail?
    private(set) var state: LoadState = .idle
    private(set) var trailer: Video?
    private(set) var isLoadingTrailer = false
    var isTrailerPresented = false

    var reviewsRoute: ReviewsRoute {
        ReviewsRoute(movieID: movie.id, movieTitle: detail?.title ?? movie.title)
    }

    private let interactor: MovieDetailInteracting
    private let router: MovieDetailRouting

    init(movie: Movie, interactor: MovieDetailInteracting, router: MovieDetailRouting) {
        self.movie = movie
        self.interactor = interactor
        self.router = router
    }

    func loadIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    func reload() async {
        if detail == nil {
            state = .loading
        }

        do {
            detail = try await interactor.fetchMovieDetail(id: movie.id)
            state = .loaded
        } catch {
            handleDetailError(error)
            return
        }

        await loadTrailer()
    }

    /// The trailer is secondary: failing to load it hides the button instead of failing the screen.
    private func loadTrailer() async {
        isLoadingTrailer = true
        defer { isLoadingTrailer = false }

        do {
            trailer = try await interactor.fetchTrailer(movieID: movie.id)
        } catch {
            if !error.isCancellation {
                Log.warning("Trailer unavailable for movie \(movie.id): \(error)")
            }
        }
    }

    func playTrailer() {
        guard trailer != nil else { return }
        isTrailerPresented = true
    }

    func trailerView() -> AnyView? {
        trailer.map { router.makeTrailerView(for: $0) }
    }

    func reviewsView(for route: ReviewsRoute) -> AnyView {
        router.makeReviewsView(for: route)
    }

    private func handleDetailError(_ error: Error) {
        // A failed pull-to-refresh keeps the details already on screen.
        guard detail == nil else { return }
        state = error.isCancellation ? .idle : .failed(APIError.message(for: error))
    }
}
