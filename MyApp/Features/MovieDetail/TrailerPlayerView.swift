import SwiftUI
import WebKit

/// Plays a YouTube trailer inside the app using WebKit for SwiftUI.
struct TrailerPlayerView: View {

    let video: Video

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let url = video.youtubeURL {
                    WebView(url: url)
                        .webViewElementFullscreenBehavior(.enabled)
                } else {
                    EmptyStateView(
                        title: "Trailer Unavailable",
                        systemImage: "play.slash",
                        message: "This trailer can't be played."
                    )
                }
            }
            .navigationTitle(video.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                }
                if let url = video.youtubeURL {
                    ToolbarItem(placement: .primaryAction) {
                        Link(destination: url) {
                            Label("Open in YouTube", systemImage: "arrow.up.right.square")
                        }
                    }
                }
            }
        }
    }
}
