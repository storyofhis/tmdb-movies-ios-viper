import SwiftUI

struct GenresView: View {

    @State private var presenter: GenresPresenter

    init(presenter: GenresPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        content
            .navigationTitle("Movie Genres")
            .navigationDestination(for: Genre.self) { genre in
                presenter.movieListView(for: genre)
            }
            .errorAlert("Couldn't Refresh", message: $presenter.alertMessage)
            .task { await presenter.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        switch presenter.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading genres…")
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await presenter.reload() }
            }
        case .empty:
            EmptyStateView(
                title: "No Genres",
                systemImage: "film.stack",
                message: "There are no movie genres to show right now."
            )
        case .loaded:
            List(presenter.genres) { genre in
                NavigationLink(value: genre) {
                    Label(genre.name, systemImage: "film")
                }
            }
            .refreshable { await presenter.reload() }
        }
    }
}
