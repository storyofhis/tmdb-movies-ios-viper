import Foundation

enum AppEnvironment {
    case development
    case production
}

enum APIConfig {
    static let environment: AppEnvironment = .development

    /// TMDB v3 API key, injected at build time:
    /// `Config/Secrets.xcconfig` → `TMDB_API_KEY` build setting → `TMDBAPIKey` in Info.plist.
    /// An empty value makes every request fail with `APIError.missingAPIKey`.
    static let apiKey: String = {
        let value = (Bundle.main.object(forInfoDictionaryKey: "TMDBAPIKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // An unexpanded "$(...)" means the build setting wasn't defined.
        return value.hasPrefix("$(") ? "" : value
    }()

    static var baseURL: URL {
        let urlString: String
        switch environment {
        case .development, .production:
            urlString = "https://api.themoviedb.org/3"
        }

        guard let url = URL(string: urlString) else {
            fatalError("Invalid base URL string: \(urlString)")
        }

        return url
    }
}

/// Each HTTP request is modeled as a small struct conforming to this protocol.
protocol APIRequest {

    associatedtype Response: Decodable
    associatedtype Body: Encodable = EmptyBody

    var method: HTTPMethod { get }
    var endpoint: Endpoint { get }
    var body: Body? { get }
}

extension APIRequest where Body == EmptyBody {
    var body: EmptyBody? { nil }
}

/// Builds the full URL for a request, appending the TMDB `api_key` query item.
func makeURL<T: APIRequest>(
    for request: T,
    baseURL: URL = APIConfig.baseURL,
    apiKey: String = APIConfig.apiKey
) throws -> URL {

    guard !apiKey.isEmpty else {
        throw APIError.missingAPIKey
    }

    guard var components = URLComponents(
        url: baseURL.appendingPathComponent(request.endpoint.path),
        resolvingAgainstBaseURL: false
    ) else {
        throw APIError.invalidURL
    }

    components.queryItems = request.endpoint.queryItems + [URLQueryItem(name: "api_key", value: apiKey)]

    guard let url = components.url else {
        throw APIError.invalidURL
    }

    return url
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

/// Abstraction over the network client so interactors can be tested with a mock.
protocol APIClientProtocol {
    func execute<R: APIRequest>(_ request: R) async throws -> R.Response
}

final class APIClient: APIClientProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder
    private let apiKey: String

    init(
        session: URLSession = .shared,
        decoder: JSONDecoder = .snakeCase,
        apiKey: String = APIConfig.apiKey
    ) {
        self.session = session
        self.decoder = decoder
        self.apiKey = apiKey
    }

    func execute<R: APIRequest>(
        _ request: R
    ) async throws -> R.Response {

        let url = try makeURL(for: request, apiKey: apiKey)

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body = request.body {
            urlRequest.httpBody = try JSONEncoder().encode(body)
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        Log.info("\(request.method.rawValue) \(request.endpoint.path)")

        let (data, response) = try await session.data(for: urlRequest)

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            Log.error("HTTP \(http.statusCode) for \(request.endpoint.path)")
            throw APIError.httpStatusCode(http.statusCode)
        }

        do {
            return try decoder.decode(R.Response.self, from: data)
        } catch {
            Log.error("Decoding \(R.Response.self) failed: \(error)")
            throw APIError.decoding(error)
        }
    }
}

extension JSONDecoder {
    /// Decoder matching TMDB's snake_case JSON keys.
    static var snakeCase: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }
}
