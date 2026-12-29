import Foundation

final class MovieListInteractor: MovieListInteracting {

    private let api: APIClientProtocol

    init(api: APIClientProtocol) {
        self.api = api
    }

    func fetchMovies(genreID: Int, page: Int) async throws -> PagedResponse<Movie> {
        try await api.execute(DiscoverMoviesRequest(genreID: genreID, page: page))
    }
}
