import SwiftUI

struct DashboardView: View {
    @Environment(AppViewModel.self) var vm

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // ── Hero ──────────────────────────────────────────
                    heroSection

                    // ── Stats grid ───────────────────────────────────
                    statsGrid

                    // ── Top deals preview ────────────────────────────
                    if !vm.topDeals.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Top deals right now")
                                .font(.headline)
                                .foregroundColor(.wwSnow)
                            ForEach(vm.topDeals.prefix(5)) { deal in
                                DealCard(deal: deal)
                            }
                        }
                    }

                    // ── Active wishes preview ────────────────────────
                    if !vm.activeWishes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Active wishes")
                                .font(.headline)
                                .foregroundColor(.wwSnow)
                            ForEach(vm.activeWishes.prefix(3)) { wish in
                                WishRow(wish: wish)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(LinearGradient.wwBackground.ignoresSafeArea())
            .navigationTitle("WishWatch")
            .navigationBarTitleDisplayMode(.large)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .refreshable {
                await vm.loadAll()
            }
        }
    }

    // MARK: - Sub-views

    private var heroSection: some View {
        VStack(spacing: 12) {
            SavingsRingView(
                saved: vm.savings.totalSaved,
                target: max(vm.savings.totalSaved * 1.5, 100)
            )
            .frame(height: 180)

            Text("You've saved")
                .font(.subheadline)
                .foregroundColor(.wwSlate)
            Text(String(format: "$%.2f", vm.savings.totalSaved))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(LinearGradient.wwSuccessGrad)
        }
        .frame(maxWidth: .infinity)
        .wwCard()
    }

    private var statsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible()), GridItem(.flexible())],
            spacing: 14
        ) {
            StatTile(
                icon: "heart.fill",
                value: "\(vm.savings.wishesTracked)",
                label: "Wishes tracked",
                tint: .wwAccent
            )
            StatTile(
                icon: "tag.fill",
                value: "\(vm.savings.dealsFound)",
                label: "Deals found",
                tint: .wwSuccess
            )
            StatTile(
                icon: "arrow.down.right",
                value: String(format: "%.0f%%", vm.savings.bestDiscountPct),
                label: "Best discount",
                tint: .wwWarning
            )
            StatTile(
                icon: "clock.fill",
                value: "\(vm.activeWishes.count)",
                label: "Active",
                tint: .wwAccentSoft
            )
        }
    }
}

// MARK: - Stat tile

private struct StatTile: View {
    let icon: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(tint)
            Text(value)
                .font(.title2.bold())
                .foregroundColor(.wwSnow)
            Text(label)
                .font(.caption)
                .foregroundColor(.wwSlate)
        }
        .frame(maxWidth: .infinity)
        .wwCard()
    }
}
