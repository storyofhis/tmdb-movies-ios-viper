import SwiftUI

struct MovieListRouter: MovieListRouting {

    let container: AppContainer

    static func build(genre: Genre, container: AppContainer) -> some View {
        let presenter = MovieListPresenter(
            genre: genre,
            interactor: MovieListInteractor(api: container.api),
            router: MovieListRouter(container: container)
        )
        return MovieListView(presenter: presenter)
    }

    func makeMovieDetailView(for movie: Movie) -> AnyView {
        AnyView(MovieDetailRouter.build(movie: movie, container: container))
    }
}
