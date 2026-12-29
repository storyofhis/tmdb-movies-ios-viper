import SwiftUI

struct MovieListView: View {

    @State private var presenter: MovieListPresenter

    init(presenter: MovieListPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        content
            .navigationTitle(presenter.genre.name)
            .navigationDestination(for: Movie.self) { movie in
                presenter.movieDetailView(for: movie)
            }
            .errorAlert("Couldn't Refresh", message: $presenter.alertMessage)
            .task { await presenter.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        switch presenter.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading movies…")
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await presenter.reload() }
            }
        case .empty:
            EmptyStateView(
                title: "No Movies",
                systemImage: "film",
                message: "There are no \(presenter.genre.name) movies to show."
            )
        case .loaded:
            list
        }
    }

    private var list: some View {
        List {
            ForEach(presenter.movies) { movie in
                NavigationLink(value: movie) {
                    MovieRow(movie: movie)
                }
                .onAppear {
                    // Unstructured so scrolling the row away doesn't cancel the page request.
                    Task { await presenter.loadMoreIfNeeded(currentItem: movie) }
                }
            }

            LoadMoreFooter(
                hasMore: presenter.hasMorePages,
                errorMessage: presenter.loadMoreError,
                loadMore: { Task { await presenter.loadMore() } },
                retry: { Task { await presenter.retryLoadMore() } }
            )
        }
        .listStyle(.plain)
        .refreshable { await presenter.reload() }
    }
}

private struct MovieRow: View {
    let movie: Movie

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteImage(url: movie.posterURL)
                .frame(width: 70, height: 105)
                .clipShape(.rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(movie.title)
                    .font(.headline)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    if let year = movie.releaseYear {
                        Text(year)
                    }
                    if let rating = movie.voteAverage, rating > 0 {
                        Label(rating.formatted(.number.precision(.fractionLength(1))), systemImage: "star.fill")
                            .labelStyle(.titleAndIcon)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let overview = movie.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
