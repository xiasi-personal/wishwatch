import SwiftUI

struct DealsView: View {
    @Environment(AppViewModel.self) var vm
    @State private var isRefreshing = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if vm.deals.isEmpty && !vm.isLoading {
                        EmptyStateView(
                            icon: "binoculars.fill",
                            title: "Scanning for deals",
                            subtitle: "We're searching Amazon, Target, Best Buy, Walmart, and more. Only high-confidence matches will appear here — no junk results."
                        )
                        .padding(.top, 60)
                    }

                    ForEach(
                        vm.deals.sorted { $0.discountPct > $1.discountPct }
                    ) { deal in
                        DealCard(deal: deal)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(LinearGradient.wwBackground.ignoresSafeArea())
            .navigationTitle("Live Deals")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            isRefreshing = true
                            await vm.refreshDeals()
                            isRefreshing = false
                        }
                    } label: {
                        if isRefreshing {
                            ProgressView()
                                .tint(.wwAccentSoft)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.wwAccentSoft)
                        }
                    }
                }
            }
            .refreshable {
                await vm.refreshDeals()
            }
        }
    }
}
