import SwiftUI
import Observation

@Observable
final class GenresPresenter {

    private(set) var genres: [Genre] = []
    private(set) var state: LoadState = .idle

    /// Set when a refresh fails while genres are already on screen.
    var alertMessage: String?

    private let interactor: GenresInteracting
    private let router: GenresRouting

    init(interactor: GenresInteracting, router: GenresRouting) {
        self.interactor = interactor
        self.router = router
    }

    /// Loads genres the first time the view appears.
    func loadIfNeeded() async {
        guard state == .idle else { return }
        await reload()
    }

    func reload() async {
        if genres.isEmpty {
            state = .loading
        }

        do {
            genres = try await interactor.fetchGenres()
            state = genres.isEmpty ? .empty : .loaded
        } catch {
            handle(error)
        }
    }

    func movieListView(for genre: Genre) -> AnyView {
        router.makeMovieListView(for: genre)
    }

    private func handle(_ error: Error) {
        if error.isCancellation {
            if genres.isEmpty { state = .idle }
            return
        }

        let message = APIError.message(for: error)
        if genres.isEmpty {
            state = .failed(message)
        } else {
            alertMessage = message
        }
    }
}
