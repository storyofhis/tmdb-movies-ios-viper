import Foundation
import Testing
@testable import MyApp

@MainActor
@Suite("Networking", .serialized)
struct NetworkingTests {

    // MARK: URL building

    @Test("URL contains path, query items and api_key")
    func makeURLAppendsAPIKey() throws {
        let url = try makeURL(
            for: DiscoverMoviesRequest(genreID: 28, page: 3),
            baseURL: URL(string: "https://api.themoviedb.org/3")!,
            apiKey: "secret"
        )
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })

        #expect(components.path == "/3/discover/movie")
        #expect(query["with_genres"] == "28")
        #expect(query["page"] == "3")
        #expect(query["api_key"] == "secret")
    }

    @Test("Missing API key fails before any request is made")
    func makeURLWithoutAPIKeyThrows() {
        #expect(throws: APIError.self) {
            try makeURL(for: GetMovieGenresRequest(), apiKey: "")
        }
    }

    // MARK: APIClient

    @Test("2xx response decodes snake_case JSON")
    func executeDecodesSuccessResponse() async throws {
        StubURLProtocol.respond(status: 200, json: #"{"genres":[{"id":28,"name":"Action"}]}"#)
        let client = APIClient(session: StubURLProtocol.makeSession(), apiKey: "key")

        let response = try await client.execute(GetMovieGenresRequest())

        #expect(response.genres == [Genre(id: 28, name: "Action")])
    }

    @Test("401 maps to an invalid API key message")
    func executeThrowsOnUnauthorized() async {
        StubURLProtocol.respond(status: 401, json: #"{"status_message":"Invalid API key"}"#)
        let client = APIClient(session: StubURLProtocol.makeSession(), apiKey: "bad")

        do {
            _ = try await client.execute(GetMovieGenresRequest())
            Issue.record("Expected an error")
        } catch {
            guard case APIError.httpStatusCode(401) = error else {
                Issue.record("Unexpected error \(error)")
                return
            }
            #expect(APIError.message(for: error).contains("Invalid TMDB API key"))
        }
    }

    @Test("Malformed JSON throws a decoding error")
    func executeThrowsOnMalformedJSON() async {
        StubURLProtocol.respond(status: 200, json: #"{"unexpected":true}"#)
        let client = APIClient(session: StubURLProtocol.makeSession(), apiKey: "key")

        do {
            _ = try await client.execute(GetMovieGenresRequest())
            Issue.record("Expected an error")
        } catch {
            guard case APIError.decoding = error else {
                Issue.record("Unexpected error \(error)")
                return
            }
        }
    }

    // MARK: Error messages

    @Test("Offline errors get a friendly message")
    func offlineMessage() {
        #expect(APIError.message(for: offlineError).contains("No internet connection"))
    }

    @Test("Cancellation is recognised and not treated as a failure")
    func cancellationDetection() {
        #expect(CancellationError().isCancellation)
        #expect(URLError(.cancelled).isCancellation)
        #expect(!offlineError.isCancellation)
    }
}

@Suite("Models")
struct ModelTests {

    @Test("Discover page decodes with pagination metadata")
    func decodeDiscoverPage() throws {
        let json = """
        {"page":1,"total_pages":42,"total_results":830,"results":[
          {"id":550,"title":"Fight Club","overview":"…","poster_path":"/a.jpg","backdrop_path":null,
           "release_date":"1999-10-15","vote_average":8.4,"vote_count":27000}
        ]}
        """
        let page = try JSONDecoder.snakeCase.decode(PagedResponse<Movie>.self, from: Data(json.utf8))

        #expect(page.totalPages == 42)
        #expect(page.results.first?.releaseYear == "1999")
        #expect(page.results.first?.posterURL?.absoluteString == "https://image.tmdb.org/t/p/w342/a.jpg")
    }

    @Test("Movie with missing optional fields still decodes")
    func decodeSparseMovie() throws {
        let json = #"{"id":1,"title":"Unknown","release_date":""}"#
        let movie = try JSONDecoder.snakeCase.decode(Movie.self, from: Data(json.utf8))

        #expect(movie.releaseYear == nil)
        #expect(movie.posterURL == nil)
    }

    @Test("Review timestamps with fractional seconds parse")
    func reviewDate() {
        #expect(Review.fixture(id: "1").createdDate != nil)
    }

    @Test("Runtime formats as hours and minutes", arguments: [
        (135, "2h 15m"), (45, "45m"), (0, nil)
    ] as [(Int, String?)])
    func runtimeFormatting(runtime: Int, expected: String?) {
        let detail = MovieDetail(
            id: 1, title: "", tagline: nil, overview: nil, posterPath: nil, backdropPath: nil,
            releaseDate: nil, runtime: runtime, voteAverage: nil, voteCount: nil,
            genres: nil, status: nil, originalLanguage: nil
        )
        #expect(detail.formattedRuntime == expected)
    }

    @Test("Pagination stops at the last page and caps at TMDB's 500-page limit")
    func paginationLimits() {
        var pagination = Pagination()
        #expect(pagination.hasMore)

        pagination.update(page: 2, totalPages: 2)
        #expect(!pagination.hasMore)

        pagination.update(page: 1, totalPages: 9_999)
        #expect(pagination.totalPages == Pagination.maxPages)
    }
}
