import SwiftUI

struct MovieDetailView: View {

    @State private var presenter: MovieDetailPresenter

    init(presenter: MovieDetailPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        content
            .navigationTitle(presenter.detail?.title ?? presenter.movie.title)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: ReviewsRoute.self) { route in
                presenter.reviewsView(for: route)
            }
            .sheet(isPresented: $presenter.isTrailerPresented) {
                presenter.trailerView()
            }
            .task { await presenter.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        switch presenter.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading movie…")
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await presenter.reload() }
            }
        case .empty:
            EmptyStateView(title: "Movie Unavailable", systemImage: "film", message: "This movie couldn't be found.")
        case .loaded:
            if let detail = presenter.detail {
                detailContent(detail)
            }
        }
    }

    private func detailContent(_ detail: MovieDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                RemoteImage(url: detail.backdropURL ?? detail.posterURL)
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)

                VStack(alignment: .leading, spacing: 20) {
                    header(detail)
                    actions
                    overview(detail)
                    facts(detail)
                }
                .padding(.horizontal)
            }
            .padding(.bottom)
        }
        .refreshable { await presenter.reload() }
    }

    private func header(_ detail: MovieDetail) -> some View {
        HStack(alignment: .top, spacing: 16) {
            RemoteImage(url: detail.posterURL)
                .frame(width: 100, height: 150)
                .clipShape(.rect(cornerRadius: 10))
                .shadow(radius: 4)

            VStack(alignment: .leading, spacing: 6) {
                Text(detail.title)
                    .typography(.title)

                if let tagline = detail.tagline, !tagline.isEmpty {
                    Text(tagline)
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    if let year = detail.releaseYear {
                        Text(year)
                    }
                    if let runtime = detail.formattedRuntime {
                        Text(runtime)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let rating = detail.voteAverage, rating > 0 {
                    Label {
                        Text("\(rating.formatted(.number.precision(.fractionLength(1)))) / 10 · \((detail.voteCount ?? 0).formatted()) votes")
                    } icon: {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 12) {
            if presenter.trailer != nil {
                Button("Watch Trailer", systemImage: "play.fill") {
                    presenter.playTrailer()
                }
                .buttonStyle(.borderedProminent)
            } else if presenter.isLoadingTrailer {
                ProgressView()
                    .padding(.horizontal)
            } else {
                Label("No trailer available", systemImage: "play.slash")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            NavigationLink(value: presenter.reviewsRoute) {
                Label("Reviews", systemImage: "text.bubble")
            }
            .buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    private func overview(_ detail: MovieDetail) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Overview")
                .font(.headline)
            if let overview = detail.overview, !overview.isEmpty {
                Text(overview)
                    .typography(.body)
            } else {
                Text("No overview available.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func facts(_ detail: MovieDetail) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let genres = detail.genres, !genres.isEmpty {
                factRow("Genres", genres.map(\.name).joined(separator: ", "))
            }
            if let releaseDate = detail.releaseDate, !releaseDate.isEmpty {
                factRow("Release Date", releaseDate)
            }
            if let status = detail.status {
                factRow("Status", status)
            }
            if let language = detail.originalLanguage {
                factRow("Language", Locale.current.localizedString(forLanguageCode: language) ?? language.uppercased())
            }
        }
    }

    private func factRow(_ title: LocalizedStringKey, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(width: 110, alignment: .leading)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
