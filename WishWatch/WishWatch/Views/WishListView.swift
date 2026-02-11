import SwiftUI

struct WishListView: View {
    @Environment(AppViewModel.self) var vm
    @State private var expandedWishId: String?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 14) {
                        if vm.wishes.isEmpty && !vm.isLoading {
                            EmptyStateView(
                                icon: "heart.slash",
                                title: "No wishes yet",
                                subtitle: "Tap + to start tracking deals on items you want."
                            )
                            .padding(.top, 60)
                        }

                        ForEach(vm.wishes) { wish in
                            WishRow(wish: wish, expanded: expandedWishId == wish.id) {
                                withAnimation(.spring(response: 0.35)) {
                                    expandedWishId = expandedWishId == wish.id ? nil : wish.id
                                }
                            }
                            .contextMenu {
                                if wish.status == .dealFound {
                                    Button {
                                        Task { await vm.markPurchased(wish.id) }
                                    } label: {
                                        Label("Mark purchased", systemImage: "checkmark.circle")
                                    }
                                }
                                Button(role: .destructive) {
                                    Task { await vm.deleteWish(wish.id) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }

                            // Show deals when expanded
                            if expandedWishId == wish.id {
                                let wishDeals = vm.dealsForWish(wish.id)
                                if wishDeals.isEmpty {
                                    VStack(spacing: 6) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "binoculars.fill")
                                                .font(.caption)
                                                .foregroundColor(.wwAccentSoft)
                                            Text("Scanning retailers…")
                                                .font(.caption.weight(.medium))
                                                .foregroundColor(.wwAccentSoft)
                                        }
                                        Text("We'll notify you when a matching deal appears. No low-quality results — only genuine matches.")
                                            .font(.caption2)
                                            .foregroundColor(.wwSlate)
                                            .multilineTextAlignment(.center)
                                    }
                                    .padding(.vertical, 8)
                                    .padding(.leading, 12)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                                } else {
                                    ForEach(wishDeals) { deal in
                                        DealCard(deal: deal, compact: true)
                                            .padding(.leading, 12)
                                            .transition(.opacity.combined(with: .move(edge: .top)))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }
                .background(LinearGradient.wwBackground.ignoresSafeArea())
                .navigationTitle("Wishes")
                .navigationBarTitleDisplayMode(.large)
                .toolbarColorScheme(.dark, for: .navigationBar)
                .refreshable {
                    await vm.loadAll()
                }

                // FAB
                Button {
                    vm.showAddWish = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                        .frame(width: 56, height: 56)
                        .background(LinearGradient.wwPrimary)
                        .clipShape(Circle())
                        .shadow(color: .wwAccent.opacity(0.5), radius: 12, y: 6)
                }
                .padding(.trailing, 24)
                .padding(.bottom, 20)
            }
            .sheet(isPresented: Bindable(vm).showAddWish) {
                AddWishSheet()
                    .environment(vm)
            }
        }
    }
}
