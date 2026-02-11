import SwiftUI

@main
struct WishWatchApp: App {
    @State private var vm = AppViewModel()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(vm)
                .preferredColorScheme(.dark)
        }
    }
}
