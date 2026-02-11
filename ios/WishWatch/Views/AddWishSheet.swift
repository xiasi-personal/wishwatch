import SwiftUI

struct AddWishSheet: View {
    @Environment(AppViewModel.self) var vm
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var category: WishCategory = .other
    @State private var maxPriceText = ""
    @State private var neededBy = ""
    @State private var isSaving = false

    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // ── Title ────────────────────────────────────
                    VStack(alignment: .leading, spacing: 6) {
                        Text("What are you looking for?")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.wwCloud)
                        TextField("e.g. Noise cancelling headphones", text: $title)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.wwBackground)
                            .cornerRadius(12)
                            .foregroundColor(.wwSnow)
                    }

                    // ── Description ──────────────────────────────
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description (optional)")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.wwCloud)
                        TextField(
                            "Brand preference, size, colour…",
                            text: $description,
                            axis: .vertical
                        )
                        .lineLimit(3...6)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(Color.wwBackground)
                        .cornerRadius(12)
                        .foregroundColor(.wwSnow)
                    }

                    // ── Category ─────────────────────────────────
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Category")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.wwCloud)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(WishCategory.allCases) { cat in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            category = cat
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(cat.emoji)
                                            Text(cat.displayName)
                                                .font(.caption.weight(.medium))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            category == cat
                                                ? AnyShapeStyle(LinearGradient.wwPrimary)
                                                : AnyShapeStyle(Color.wwBackground)
                                        )
                                        .foregroundColor(category == cat ? .white : .wwCloud)
                                        .cornerRadius(20)
                                    }
                                }
                            }
                        }
                    }

                    // ── Max price ────────────────────────────────
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Budget ceiling (optional)")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.wwCloud)
                        TextField("$0.00", text: $maxPriceText)
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.wwBackground)
                            .cornerRadius(12)
                            .foregroundColor(.wwSnow)
                    }

                    // ── Needed by ────────────────────────────────
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Need it by (optional)")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(.wwCloud)
                        TextField("e.g. Mar 15 or anytime", text: $neededBy)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.wwBackground)
                            .cornerRadius(12)
                            .foregroundColor(.wwSnow)
                    }

                    // ── Submit ────────────────────────────────────
                    Button {
                        Task { await save() }
                    } label: {
                        HStack {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isSaving ? "Saving…" : "Track this wish")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            isValid
                                ? AnyShapeStyle(LinearGradient.wwPrimary)
                                : AnyShapeStyle(Color.wwSlate.opacity(0.3))
                        )
                        .foregroundColor(.white)
                        .cornerRadius(14)
                    }
                    .disabled(!isValid || isSaving)
                }
                .padding(20)
            }
            .background(Color.wwSurface.ignoresSafeArea())
            .navigationTitle("New wish")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.wwAccentSoft)
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        let maxPrice = Double(maxPriceText)
        await vm.addWish(
            title: title,
            description: description.isEmpty ? nil : description,
            category: category,
            maxPrice: maxPrice,
            neededBy: neededBy.isEmpty ? nil : neededBy
        )
        isSaving = false
        dismiss()
    }
}
