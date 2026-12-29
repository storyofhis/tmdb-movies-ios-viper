import Foundation
import SwiftUI
@testable import MyApp

// MARK: - Fixtures

extension Genre {
    static let action = Genre(id: 28, name: "Action")
    static let drama = Genre(id: 18, name: "Drama")
}

extension Movie {
    static func fixture(id: Int, title: String? = nil) -> Movie {
        Movie(
            id: id,
            title: title ?? "Movie \(id)",
            overview: "Overview \(id)",
            posterPath: "/poster\(id).jpg",
            backdropPath: nil,
            releaseDate: "2024-01-01",
            voteAverage: 7.5,
            voteCount: 100
        )
    }
}

extension MovieDetail {
    static func fixture(id: Int = 1) -> MovieDetail {
        MovieDetail(
            id: id,
            title: "Movie \(id)",
            tagline: "Tagline",
            overview: "Overview",
            posterPath: "/poster.jpg",
            backdropPath: "/backdrop.jpg",
            releaseDate: "2024-05-01",
            runtime: 135,
            voteAverage: 8.1,
            voteCount: 2000,
            genres: [.action],
            status: "Released",
            originalLanguage: "en"
        )
    }
}

extension Review {
    static func fixture(id: String) -> Review {
        Review(
            id: id,
            author: "author-\(id)",
            authorDetails: AuthorDetails(name: "Author \(id)", username: "user\(id)", avatarPath: nil, rating: 8),
            content: "Review \(id)",
            createdAt: "2024-02-13T23:16:19.538Z",
            url: nil
        )
    }
}

extension Video {
    static func fixture(
        id: String = UUID().uuidString,
        key: String = "abc123",
        site: String = "YouTube",
        type: String = "Trailer",
        official: Bool? = true
    ) -> Video {
        Video(id: id, key: key, name: "\(type) \(id)", site: site, type: type, official: official)
    }
}

func page<Item>(_ items: [Item], page: Int, totalPages: Int) -> PagedResponse<Item> {
    PagedResponse(page: page, results: items, totalPages: totalPages, totalResults: items.count * totalPages)
}

let offlineError = URLError(.notConnectedToInternet)

// MARK: - API client

@MainActor
final class MockAPIClient: APIClientProtocol {
    /// Responses keyed by endpoint path.
    var responses: [String: Any] = [:]
    var error: Error?
    private(set) var requestedEndpoints: [Endpoint] = []

    func execute<R: APIRequest>(_ request: R) async throws -> R.Response {
        requestedEndpoints.append(request.endpoint)
        if let error { throw error }
        guard let response = responses[request.endpoint.path] as? R.Response else {
            throw APIError.invalidResponse
        }
        return response
    }
}

// MARK: - Interactors

@MainActor
final class MockGenresInteractor: GenresInteracting {
    var result: Result<[Genre], Error> = .success([])
    private(set) var callCount = 0

    func fetchGenres() async throws -> [Genre] {
        callCount += 1
        return try result.get()
    }
}

@MainActor
final class MockMovieListInteractor: MovieListInteracting {
    /// Result for each requested page; a missing page throws.
    var pages: [Int: Result<PagedResponse<Movie>, Error>] = [:]
    private(set) var requestedPages: [Int] = []

    func fetchMovies(genreID: Int, page: Int) async throws -> PagedResponse<Movie> {
        requestedPages.append(page)
        guard let result = pages[page] else { throw APIError.invalidResponse }
        return try result.get()
    }
}

@MainActor
final class MockMovieDetailInteractor: MovieDetailInteracting {
    var detailResult: Result<MovieDetail, Error> = .success(.fixture())
    var trailerResult: Result<Video?, Error> = .success(nil)

    func fetchMovieDetail(id: Int) async throws -> MovieDetail {
        try detailResult.get()
    }

    func fetchTrailer(movieID: Int) async throws -> Video? {
        try trailerResult.get()
    }
}

@MainActor
final class MockReviewsInteractor: ReviewsInteracting {
    var pages: [Int: Result<PagedResponse<Review>, Error>] = [:]
    private(set) var requestedPages: [Int] = []

    func fetchReviews(movieID: Int, page: Int) async throws -> PagedResponse<Review> {
        requestedPages.append(page)
        guard let result = pages[page] else { throw APIError.invalidResponse }
        return try result.get()
    }
}

// MARK: - Routers

@MainActor
final class MockGenresRouter: GenresRouting {
    private(set) var routedGenres: [Genre] = []

    func makeMovieListView(for genre: Genre) -> AnyView {
        routedGenres.append(genre)
        return AnyView(EmptyView())
    }
}

@MainActor
final class MockMovieListRouter: MovieListRouting {
    private(set) var routedMovies: [Movie] = []

    func makeMovieDetailView(for movie: Movie) -> AnyView {
        routedMovies.append(movie)
        return AnyView(EmptyView())
    }
}

@MainActor
final class MockMovieDetailRouter: MovieDetailRouting {
    private(set) var routedReviews: [ReviewsRoute] = []
    private(set) var routedTrailers: [Video] = []

    func makeReviewsView(for route: ReviewsRoute) -> AnyView {
        routedReviews.append(route)
        return AnyView(EmptyView())
    }

    func makeTrailerView(for video: Video) -> AnyView {
        routedTrailers.append(video)
        return AnyView(EmptyView())
    }
}

// MARK: - URLSession stub

/// Intercepts URLSession requests so `APIClient` can be tested without the network.
final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    static func respond(status: Int, json: String) {
        handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return (response, Data(json.utf8))
        }
    }
}
