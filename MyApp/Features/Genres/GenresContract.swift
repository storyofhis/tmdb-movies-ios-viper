import SwiftUI

// VIPER contract for the Genres module.
// View ⇄ Presenter → Interactor (data) / Router (navigation). Entity: `Genre`.

protocol GenresInteracting {
    func fetchGenres() async throws -> [Genre]
}

protocol GenresRouting {
    func makeMovieListView(for genre: Genre) -> AnyView
}
