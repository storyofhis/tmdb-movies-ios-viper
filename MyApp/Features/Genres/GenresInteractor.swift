import Foundation

final class GenresInteractor: GenresInteracting {

    private let api: APIClientProtocol

    init(api: APIClientProtocol) {
        self.api = api
    }

    func fetchGenres() async throws -> [Genre] {
        try await api.execute(GetMovieGenresRequest()).genres
    }
}
