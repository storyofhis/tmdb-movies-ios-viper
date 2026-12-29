import SwiftUI

struct ReviewsView: View {

    @State private var presenter: ReviewsPresenter

    init(presenter: ReviewsPresenter) {
        _presenter = State(initialValue: presenter)
    }

    var body: some View {
        content
            .navigationTitle("Reviews")
            .navigationSubtitle(presenter.route.movieTitle)
            .errorAlert("Couldn't Refresh", message: $presenter.alertMessage)
            .task { await presenter.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        switch presenter.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading reviews…")
        case .failed(let message):
            ErrorStateView(message: message) {
                Task { await presenter.reload() }
            }
        case .empty:
            EmptyStateView(
                title: "No Reviews Yet",
                systemImage: "text.bubble",
                message: "Nobody has reviewed \(presenter.route.movieTitle) yet."
            )
        case .loaded:
            list
        }
    }

    private var list: some View {
        List {
            ForEach(presenter.reviews) { review in
                ReviewRow(review: review)
                    .onAppear {
                        Task { await presenter.loadMoreIfNeeded(currentItem: review) }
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

private struct ReviewRow: View {
    let review: Review

    @State private var isExpanded = false

    private static let collapsedLineLimit = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "person.crop.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading) {
                    Text(review.authorDetails?.name.flatMap { $0.isEmpty ? nil : $0 } ?? review.author)
                        .font(.headline)
                    if let date = review.createdDate {
                        Text(date, format: .dateTime.day().month().year())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if let rating = review.authorDetails?.rating {
                    Label(rating.formatted(.number.precision(.fractionLength(0...1))), systemImage: "star.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }

            Text(review.content)
                .font(.callout)
                .lineLimit(isExpanded ? nil : Self.collapsedLineLimit)

            Button(isExpanded ? "Show Less" : "Read More") {
                withAnimation { isExpanded.toggle() }
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 6)
    }
}
