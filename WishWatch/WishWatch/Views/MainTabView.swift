import SwiftUI

struct MainTabView: View {
    @Environment(AppViewModel.self) var vm
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar.fill")
                }
                .tag(0)

            WishListView()
                .tabItem {
                    Label("Wishes", systemImage: "heart.fill")
                }
                .tag(1)

            DealsView()
                .tabItem {
                    Label("Deals", systemImage: "tag.fill")
                }
                .tag(2)
        }
        .tint(Color.wwAccent)
        .task {
            await vm.loadAll()
        }
    }
}
