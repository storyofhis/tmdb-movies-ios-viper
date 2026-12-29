import Foundation

/// The top-level state of a screen, driven by its presenter.
nonisolated enum LoadState: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
}
