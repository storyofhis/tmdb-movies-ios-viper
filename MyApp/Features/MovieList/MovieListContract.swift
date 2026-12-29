import SwiftUI

// VIPER contract for the MovieList (discover by genre) module. Entity: `Movie`.

protocol MovieListInteracting {
    func fetchMovies(genreID: Int, page: Int) async throws -> PagedResponse<Movie>
}

protocol MovieListRouting {
    func makeMovieDetailView(for movie: Movie) -> AnyView
}
