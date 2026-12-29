import SwiftUI

struct GenresRouter: GenresRouting {

    let container: AppContainer

    /// Assembles the Genres module (View + Presenter + Interactor + Router).
    static func build(container: AppContainer) -> some View {
        let presenter = GenresPresenter(
            interactor: GenresInteractor(api: container.api),
            router: GenresRouter(container: container)
        )
        return GenresView(presenter: presenter)
    }

    func makeMovieListView(for genre: Genre) -> AnyView {
        AnyView(MovieListRouter.build(genre: genre, container: container))
    }
}
