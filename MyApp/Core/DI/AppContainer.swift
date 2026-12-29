import Foundation

/// Single source of truth for app dependencies. Created once at the app entry point
/// and handed to each VIPER module's router, which wires it into interactors.
final class AppContainer {

    let api: APIClientProtocol

    init(api: APIClientProtocol = APIClient()) {
        self.api = api
    }
}
