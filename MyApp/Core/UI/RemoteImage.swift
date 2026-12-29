import SwiftUI

/// Async image with a neutral placeholder for loading and failure.
struct RemoteImage: View {
    let url: URL?
    var placeholderSystemImage = "film"

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFill()
            } else if phase.error != nil || url == nil {
                placeholder(systemImage: placeholderSystemImage)
            } else {
                placeholder(systemImage: nil)
                    .overlay { ProgressView() }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func placeholder(systemImage: String?) -> some View {
        Rectangle()
            .fill(.quaternary)
            .overlay {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
    }
}
