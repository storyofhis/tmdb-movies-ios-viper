import SwiftUI

enum ReviewsRouter {

    static func build(route: ReviewsRoute, container: AppContainer) -> some View {
        let presenter = ReviewsPresenter(
            route: route,
            interactor: ReviewsInteractor(api: container.api)
        )
        return ReviewsView(presenter: presenter)
    }
}
