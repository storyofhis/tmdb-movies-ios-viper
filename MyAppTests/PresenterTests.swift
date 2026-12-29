import Foundation
import Testing
@testable import MyApp

// MARK: - Genres

@MainActor
@Suite("GenresPresenter")
struct GenresPresenterTests {

    let interactor = MockGenresInteractor()
    let router = MockGenresRouter()

    var presenter: GenresPresenter { GenresPresenter(interactor: interactor, router: router) }

    @Test("Loads genres")
    func loadSuccess() async {
        interactor.result = .success([.action, .drama])
        let presenter = presenter

        await presenter.loadIfNeeded()

        #expect(presenter.state == .loaded)
        #expect(presenter.genres == [.action, .drama])
    }

    @Test("Shows empty state when there are no genres")
    func loadEmpty() async {
        interactor.result = .success([])
        let presenter = presenter

        await presenter.loadIfNeeded()

        #expect(presenter.state == .empty)
    }

    @Test("Shows error state when loading fails, then recovers on retry")
    func loadFailureThenRetry() async {
        interactor.result = .failure(offlineError)
        let presenter = presenter

        await presenter.loadIfNeeded()
        #expect(presenter.state == .failed(APIError.message(for: offlineError)))

        interactor.result = .success([.action])
        await presenter.reload()
        #expect(presenter.state == .loaded)
    }

    @Test("Failed refresh keeps genres on screen and shows an alert")
    func refreshFailureKeepsContent() async {
        interactor.result = .success([.action])
        let presenter = presenter
        await presenter.loadIfNeeded()

        interactor.result = .failure(offlineError)
        await presenter.reload()

        #expect(presenter.state == .loaded)
        #expect(presenter.genres == [.action])
        #expect(presenter.alertMessage != nil)
    }

    @Test("loadIfNeeded only fetches once")
    func loadIfNeededIsIdempotent() async {
        interactor.result = .success([.action])
        let presenter = presenter

        await presenter.loadIfNeeded()
        await presenter.loadIfNeeded()

        #expect(interactor.callCount == 1)
    }

    @Test("Cancellation returns to idle instead of showing an error")
    func cancellation() async {
        interactor.result = .failure(CancellationError())
        let presenter = presenter

        await presenter.loadIfNeeded()

        #expect(presenter.state == .idle)
    }

    @Test("Selecting a genre routes to its movie list")
    func routing() {
        _ = presenter.movieListView(for: .drama)
        #expect(router.routedGenres == [.drama])
    }
}

// MARK: - Movie list

@MainActor
@Suite("MovieListPresenter")
struct MovieListPresenterTests {

    let interactor = MockMovieListInteractor()
    let router = MockMovieListRouter()

    func makePresenter() -> MovieListPresenter {
        MovieListPresenter(genre: .action, interactor: interactor, router: router)
    }

    func movies(_ ids: ClosedRange<Int>) -> [Movie] {
        ids.map { Movie.fixture(id: $0) }
    }

    @Test("Loads the first page")
    func firstPage() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 3))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .loaded)
        #expect(presenter.movies.count == 20)
        #expect(presenter.hasMorePages)
    }

    @Test("Endless scrolling appends the next page")
    func loadsNextPage() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 3))
        interactor.pages[2] = .success(page(movies(21...40), page: 2, totalPages: 3))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMoreIfNeeded(currentItem: presenter.movies[19])

        #expect(presenter.movies.count == 40)
        #expect(interactor.requestedPages == [1, 2])
    }

    @Test("Rows far from the end don't trigger a page load")
    func noPrefetchFarFromEnd() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 3))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMoreIfNeeded(currentItem: presenter.movies[0])

        #expect(interactor.requestedPages == [1])
    }

    @Test("Stops requesting after the last page")
    func stopsAtLastPage() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 1))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMore()

        #expect(!presenter.hasMorePages)
        #expect(interactor.requestedPages == [1])
    }

    @Test("Duplicate movies across pages are skipped")
    func deduplicates() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 2))
        interactor.pages[2] = .success(page(movies(18...25), page: 2, totalPages: 2))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMore()

        #expect(presenter.movies.map(\.id) == Array(1...25))
    }

    @Test("Shows empty state when the genre has no movies")
    func empty() async {
        interactor.pages[1] = .success(page([Movie](), page: 1, totalPages: 0))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .empty)
    }

    @Test("First page failure shows an error state")
    func firstPageFailure() async {
        interactor.pages[1] = .failure(APIError.httpStatusCode(500))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .failed(APIError.message(for: APIError.httpStatusCode(500))))
        #expect(presenter.movies.isEmpty)
    }

    @Test("Next page failure keeps movies, shows inline error, and retry recovers")
    func nextPageFailureAndRetry() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 3))
        interactor.pages[2] = .failure(offlineError)
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMore()
        #expect(presenter.movies.count == 20)
        #expect(presenter.loadMoreError != nil)
        #expect(presenter.state == .loaded)

        // While the error is shown, scrolling doesn't spam retries.
        await presenter.loadMore()
        #expect(interactor.requestedPages == [1, 2])

        interactor.pages[2] = .success(page(movies(21...40), page: 2, totalPages: 3))
        await presenter.retryLoadMore()
        #expect(presenter.loadMoreError == nil)
        #expect(presenter.movies.count == 40)
    }

    @Test("Failed refresh keeps movies and shows an alert")
    func refreshFailure() async {
        interactor.pages[1] = .success(page(movies(1...20), page: 1, totalPages: 3))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        interactor.pages[1] = .failure(offlineError)
        await presenter.reload()

        #expect(presenter.movies.count == 20)
        #expect(presenter.alertMessage != nil)
    }

    @Test("Selecting a movie routes to its detail")
    func routing() {
        _ = makePresenter().movieDetailView(for: .fixture(id: 9))
        #expect(router.routedMovies.map(\.id) == [9])
    }
}

// MARK: - Movie detail

@MainActor
@Suite("MovieDetailPresenter")
struct MovieDetailPresenterTests {

    let interactor = MockMovieDetailInteractor()
    let router = MockMovieDetailRouter()

    func makePresenter() -> MovieDetailPresenter {
        MovieDetailPresenter(movie: .fixture(id: 1), interactor: interactor, router: router)
    }

    @Test("Loads detail and trailer")
    func success() async {
        let trailer = Video.fixture(id: "t")
        interactor.trailerResult = .success(trailer)
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .loaded)
        #expect(presenter.detail?.title == "Movie 1")
        #expect(presenter.trailer == trailer)

        presenter.playTrailer()
        #expect(presenter.isTrailerPresented)
        _ = presenter.trailerView()
        #expect(router.routedTrailers == [trailer])
    }

    @Test("Missing trailer keeps the screen loaded and can't be played")
    func noTrailer() async {
        interactor.trailerResult = .success(nil)
        let presenter = makePresenter()

        await presenter.loadIfNeeded()
        presenter.playTrailer()

        #expect(presenter.state == .loaded)
        #expect(!presenter.isTrailerPresented)
        #expect(presenter.trailerView() == nil)
    }

    @Test("Trailer failure doesn't fail the screen")
    func trailerFailure() async {
        interactor.trailerResult = .failure(offlineError)
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .loaded)
        #expect(presenter.trailer == nil)
    }

    @Test("Detail failure shows an error state")
    func detailFailure() async {
        interactor.detailResult = .failure(APIError.httpStatusCode(404))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .failed(APIError.message(for: APIError.httpStatusCode(404))))
    }

    @Test("Reviews route carries the movie id and title")
    func reviewsRouting() async {
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        _ = presenter.reviewsView(for: presenter.reviewsRoute)

        #expect(router.routedReviews == [ReviewsRoute(movieID: 1, movieTitle: "Movie 1")])
    }
}

// MARK: - Reviews

@MainActor
@Suite("ReviewsPresenter")
struct ReviewsPresenterTests {

    let interactor = MockReviewsInteractor()

    func makePresenter() -> ReviewsPresenter {
        ReviewsPresenter(route: ReviewsRoute(movieID: 1, movieTitle: "Movie 1"), interactor: interactor)
    }

    func reviews(_ ids: ClosedRange<Int>) -> [Review] {
        ids.map { Review.fixture(id: String($0)) }
    }

    @Test("Loads and paginates reviews")
    func pagination() async {
        interactor.pages[1] = .success(page(reviews(1...20), page: 1, totalPages: 2))
        interactor.pages[2] = .success(page(reviews(21...25), page: 2, totalPages: 2))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()
        await presenter.loadMoreIfNeeded(currentItem: presenter.reviews[19])

        #expect(presenter.reviews.count == 25)
        #expect(!presenter.hasMorePages)
    }

    @Test("Shows empty state when a movie has no reviews")
    func empty() async {
        interactor.pages[1] = .success(page([Review](), page: 1, totalPages: 0))
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .empty)
    }

    @Test("Shows an error state when reviews fail to load")
    func failure() async {
        interactor.pages[1] = .failure(offlineError)
        let presenter = makePresenter()

        await presenter.loadIfNeeded()

        #expect(presenter.state == .failed(APIError.message(for: offlineError)))
    }

    @Test("Next page failure is shown inline and keeps existing reviews")
    func nextPageFailure() async {
        interactor.pages[1] = .success(page(reviews(1...20), page: 1, totalPages: 2))
        interactor.pages[2] = .failure(APIError.httpStatusCode(429))
        let presenter = makePresenter()
        await presenter.loadIfNeeded()

        await presenter.loadMore()

        #expect(presenter.reviews.count == 20)
        #expect(presenter.loadMoreError == APIError.message(for: APIError.httpStatusCode(429)))
    }
}
