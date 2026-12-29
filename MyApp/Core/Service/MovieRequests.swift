import Foundation

/// `GET /genre/movie/list` — official movie genres.
struct GetMovieGenresRequest: APIRequest {
    typealias Response = GenreListResponse

    let method: HTTPMethod = .get

    var endpoint: Endpoint {
        Endpoint(path: "genre/movie/list", queryItems: [
            URLQueryItem(name: "language", value: "en-US")
        ])
    }
}

/// `GET /discover/movie` — movies filtered by genre, most popular first.
struct DiscoverMoviesRequest: APIRequest {
    typealias Response = PagedResponse<Movie>

    let genreID: Int
    let page: Int
    let method: HTTPMethod = .get

    var endpoint: Endpoint {
        Endpoint(path: "discover/movie", queryItems: [
            URLQueryItem(name: "with_genres", value: String(genreID)),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "sort_by", value: "popularity.desc"),
            URLQueryItem(name: "include_adult", value: "false"),
            URLQueryItem(name: "language", value: "en-US")
        ])
    }
}

/// `GET /movie/{id}` — primary information about a movie.
struct GetMovieDetailRequest: APIRequest {
    typealias Response = MovieDetail

    let movieID: Int
    let method: HTTPMethod = .get

    var endpoint: Endpoint {
        Endpoint(path: "movie/\(movieID)", queryItems: [
            URLQueryItem(name: "language", value: "en-US")
        ])
    }
}

/// `GET /movie/{id}/reviews` — paginated user reviews.
struct GetMovieReviewsRequest: APIRequest {
    typealias Response = PagedResponse<Review>

    let movieID: Int
    let page: Int
    let method: HTTPMethod = .get

    var endpoint: Endpoint {
        Endpoint(path: "movie/\(movieID)/reviews", queryItems: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "language", value: "en-US")
        ])
    }
}

/// `GET /movie/{id}/videos` — trailers, teasers and clips.
struct GetMovieVideosRequest: APIRequest {
    typealias Response = VideoListResponse

    let movieID: Int
    let method: HTTPMethod = .get

    var endpoint: Endpoint {
        Endpoint(path: "movie/\(movieID)/videos")
    }
}
