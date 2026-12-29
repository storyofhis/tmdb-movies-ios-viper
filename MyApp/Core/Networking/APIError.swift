import Foundation

enum APIError: Error, LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case httpStatusCode(Int)
    case decoding(Error)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "TMDB API key is missing. Set it in APIConfig.apiKey."
        case .invalidURL:
            return "Invalid URL."
        case .invalidResponse:
            return "The server returned an invalid response."
        case .httpStatusCode(let code):
            switch code {
            case 401:
                return "Invalid TMDB API key. Check APIConfig.apiKey."
            case 404:
                return "The requested content could not be found."
            case 429:
                return "Too many requests. Please wait a moment and try again."
            case 500...599:
                return "The server is having problems (HTTP \(code)). Please try again later."
            default:
                return "Request failed with HTTP \(code)."
            }
        case .decoding:
            return "We couldn't read the server's response."
        }
    }

    /// A user-facing message for any error thrown by the networking layer.
    static func message(for error: Error) -> String {
        if let apiError = error as? APIError, let description = apiError.errorDescription {
            return description
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "No internet connection. Check your connection and try again."
            case .timedOut:
                return "The request timed out. Please try again."
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                return "Can't reach the server. Please try again later."
            default:
                break
            }
        }

        return error.localizedDescription
    }
}

extension Error {
    /// `true` when the error only signals that the task was cancelled (e.g. the view disappeared).
    var isCancellation: Bool {
        if self is CancellationError { return true }
        if let urlError = self as? URLError, urlError.code == .cancelled { return true }
        return false
    }
}
