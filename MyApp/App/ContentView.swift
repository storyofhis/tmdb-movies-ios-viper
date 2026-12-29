import SwiftUI

/// Root view: hosts the navigation stack, starting at the Genres module.
struct ContentView: View {

    let container: AppContainer

    var body: some View {
        NavigationStack {
            GenresRouter.build(container: container)
        }
    }
}

#Preview {
    ContentView(container: AppContainer())
}
