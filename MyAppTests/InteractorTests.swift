import Foundation
import Testing
@testable import MyApp

@MainActor
@Suite("Interactors")
struct InteractorTests {

    @Test("Genres interactor returns genres from the API")
    func genresSuccess() async throws {
        let api = MockAPIClient()
        api.responses["genre/movie/list"] = GenreListResponse(genres: [.action, .drama])

        let genres = try await GenresInteractor(api: api).fetchGenres()

        #expect(genres == [.action, .drama])
    }

    @Test("Genres interactor propagates API errors")
    func genresFailure() async {
        let api = MockAPIClient()
        api.error = offlineError

        await #expect(throws: URLError.self) {
            try await GenresInteractor(api: api).fetchGenres()
        }
    }

    @Test("Movie list interactor requests the right genre and page")
    func movieListRequest() async throws {
        let api = MockAPIClient()
        api.responses["discover/movie"] = page([Movie.fixture(id: 1)], page: 2, totalPages: 5)

        let result = try await MovieListInteractor(api: api).fetchMovies(genreID: 28, page: 2)

        #expect(result.page == 2)
        let query = api.requestedEndpoints.first?.queryItems ?? []
        #expect(query.contains(URLQueryItem(name: "with_genres", value: "28")))
        #expect(query.contains(URLQueryItem(name: "page", value: "2")))
    }

    @Test("Reviews interactor requests the movie's reviews")
    func reviewsRequest() async throws {
        let api = MockAPIClient()
        api.responses["movie/550/reviews"] = page([Review.fixture(id: "a")], page: 1, totalPages: 1)

        let result = try await ReviewsInteractor(api: api).fetchReviews(movieID: 550, page: 1)

        #expect(result.results.map(\.id) == ["a"])
    }

    @Test("Trailer prefers the official YouTube trailer")
    func preferredTrailerOfficial() {
        let videos: [Video] = [
            .fixture(id: "teaser", type: "Teaser"),
            .fixture(id: "vimeo", site: "Vimeo", type: "Trailer"),
            .fixture(id: "unofficial", type: "Trailer", official: false),
            .fixture(id: "official", type: "Trailer", official: true)
        ]
        #expect(MovieDetailInteractor.preferredTrailer(from: videos)?.id == "official")
    }

    @Test("Trailer falls back to a teaser, then any YouTube video")
    func preferredTrailerFallbacks() {
        #expect(MovieDetailInteractor.preferredTrailer(from: [
            .fixture(id: "clip", type: "Clip"),
            .fixture(id: "teaser", type: "Teaser")
        ])?.id == "teaser")

        #expect(MovieDetailInteractor.preferredTrailer(from: [
            .fixture(id: "clip", type: "Clip")
        ])?.id == "clip")
    }

    @Test("No trailer when there are no YouTube videos")
    func preferredTrailerNone() {
        #expect(MovieDetailInteractor.preferredTrailer(from: []) == nil)
        #expect(MovieDetailInteractor.preferredTrailer(from: [.fixture(site: "Vimeo")]) == nil)
    }

    @Test("Detail interactor returns the trailer picked from videos")
    func detailTrailer() async throws {
        let api = MockAPIClient()
        api.responses["movie/7/videos"] = VideoListResponse(results: [.fixture(id: "t", key: "yt")])

        let trailer = try await MovieDetailInteractor(api: api).fetchTrailer(movieID: 7)

        #expect(trailer?.youtubeURL?.absoluteString == "https://www.youtube.com/watch?v=yt")
    }
}
