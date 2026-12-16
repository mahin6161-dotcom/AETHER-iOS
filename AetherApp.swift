import SwiftUI

@main
struct AETHER: App {
    @State private var selection = 0

    var body: some Scene {
        WindowGroup {
            HomeView(selection: $selection)
        }
    }
}
