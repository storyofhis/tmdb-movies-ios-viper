# Mandiri — TMDB Movies (iOS, VIPER)

A SwiftUI movie browser built against [The Movie Database (TMDB)](https://www.themoviedb.org/documentation/api) API, structured with the VIPER architecture. Browse genres → discover movies by genre → view movie details, trailer, and reviews.

## Features

- **Genres** — list of official TMDB movie genres.
- **Movie List** — movies discovered by genre, sorted by popularity, with endless-scroll pagination.
- **Movie Detail** — poster/backdrop, overview, runtime, rating, genres, release info, and an in-app YouTube trailer player (WebKit).
- **Reviews** — paginated user reviews with expandable text.
- Pull-to-refresh, inline "load more" error/retry, and graceful empty/error states on every screen.

## Architecture

VIPER, one module per screen:

```
View  ⇄  Presenter  →  Interactor  (data: APIClientProtocol)
                    →  Router      (navigation: builds the next module)
```

- **View** — SwiftUI `View`, owns a `@State` presenter, renders by switching over `LoadState`.
- **Presenter** — `@Observable` class holding all screen state (loading/empty/error/loaded, pagination, alerts). No SwiftUI/UIKit imports beyond `Observation`.
- **Interactor** — talks to `APIClientProtocol`, maps requests to models. Protocol-based so it can be mocked in tests.
- **Router** — assembles a module (`static func build(...)`) and builds the next module when navigation is triggered. Type-erased with `AnyView` to keep the routing protocols simple.

Modules: `Genres → MovieList → MovieDetail → Reviews` (and `MovieDetail → TrailerPlayerView`, presented as a sheet).

```
MyApp/
├── App/                 Entry point (MyApp, ContentView)
├── Core/
│   ├── DI/              AppContainer — single source of truth for shared dependencies
│   ├── Model/            Decodable entities (Genre, Movie, MovieDetail, Review, Video, …)
│   ├── Networking/      APIClient, APIRequest, Endpoint, APIError, TMDBImage
│   ├── Service/         Request definitions (one struct per TMDB endpoint)
│   ├── Logging/         Minimal console logger
│   └── UI/              Reusable view building blocks (RemoteImage, state views, typography)
└── Features/
    ├── Genres/
    ├── MovieList/
    ├── MovieDetail/
    └── Reviews/
        └── <Module>Contract.swift / Interactor.swift / Presenter.swift / Router.swift / View.swift
```

Each feature folder follows the same five-file VIPER contract, so any module can be read top-to-bottom the same way.

## Requirements

- Xcode 27.1+
- iOS 27+ (simulator or device)
- A free [TMDB account](https://www.themoviedb.org/signup) and v3 API key

## Setup

1. Clone the repo and open `Mandiri.xcodeproj`.
2. Get a TMDB v3 API key from **[themoviedb.org/settings/api](https://www.themoviedb.org/settings/api)** (the short 32-character "API Key", not the longer v4 bearer token).
3. Create your local secrets file from the template:
   ```bash
   cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig
   ```
4. Open `Config/Secrets.xcconfig` and set your key:
   ```
   TMDB_API_KEY = your_tmdb_api_key_here
   ```
5. Build and run the `MyApp` scheme.

`Config/Secrets.xcconfig` is listed in `.gitignore` and is never committed. Without it, `TMDB_API_KEY` resolves to an empty string and the app shows a "missing API key" error state instead of failing to compile — see `APIConfig.apiKey` in `Core/Networking/APIClient.swift`.

```
Config/Secrets.example.xcconfig  →  committed template, empty key
Config/Secrets.xcconfig          →  gitignored, your real key
Config/Shared.xcconfig           →  base settings, includes Secrets.xcconfig if present
Config/Info.plist                →  exposes TMDB_API_KEY to the app as TMDBAPIKey
```

## Testing

47 Swift Testing cases across three files in `MyAppTests/`:

| File | Covers |
|---|---|
| `NetworkingTests.swift` | URL/query construction, HTTP status mapping, JSON decoding (snake_case, optional fields, malformed payloads), offline/cancellation error messages, pagination capping |
| `InteractorTests.swift` | Each interactor's request/response mapping, trailer selection fallback order (official trailer → trailer → teaser → any video) |
| `PresenterTests.swift` | Load/empty/error/loaded state transitions, pagination and endless scroll, duplicate-page dedup, pull-to-refresh error handling, navigation routing, request cancellation |

Run from Xcode (⌘U) or from the command line:

```bash
xcodebuild -project Mandiri.xcodeproj -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

**Last verified run:** `Test run with 46 tests in 7 suites passed after 0.116 seconds.` · `** TEST SUCCEEDED **`

Network calls are stubbed with a custom `URLProtocol` (`StubURLProtocol`); no live network access or real API key is needed to run the suite.

## Tech notes

- Swift 6 concurrency throughout (`async`/`await`, `@Observable`, `Sendable` models); no Combine, no UIKit.
- `AppContainer` is the single composition root — one `APIClientProtocol` instance is created at launch and threaded through every router.
- Pagination (`Pagination`) tracks TMDB's page/total-pages and caps at TMDB's hard 500-page limit; a `generation` counter on each presenter discards stale in-flight responses after a reload.
- `APIError.message(for:)` turns raw `Error`s (HTTP status, decoding, `URLError`) into user-facing copy.
- `ContentUnavailableView` is used for empty/error states, matching current Apple HIG.
