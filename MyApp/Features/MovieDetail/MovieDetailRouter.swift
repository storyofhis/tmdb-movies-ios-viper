import SwiftUI

struct MovieDetailRouter: MovieDetailRouting {

    let container: AppContainer

    static func build(movie: Movie, container: AppContainer) -> some View {
        let presenter = MovieDetailPresenter(
            movie: movie,
            interactor: MovieDetailInteractor(api: container.api),
            router: MovieDetailRouter(container: container)
        )
        return MovieDetailView(presenter: presenter)
    }

    func makeReviewsView(for route: ReviewsRoute) -> AnyView {
        AnyView(ReviewsRouter.build(route: route, container: container))
    }

    func makeTrailerView(for video: Video) -> AnyView {
        AnyView(TrailerPlayerView(video: video))
    }
}
