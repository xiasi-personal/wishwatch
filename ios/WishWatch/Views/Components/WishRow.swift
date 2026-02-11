import SwiftUI

struct WishRow: View {
    let wish: Wish
    var expanded: Bool = false
    var onTap: (() -> Void)? = nil

    var body: some View {
        Button {
            onTap?()
        } label: {
            HStack(spacing: 14) {
                // Category emoji bubble
                Text(wish.category.emoji)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Color.wwAccent.opacity(0.15))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(wish.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.wwSnow)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        StatusPill(status: wish.status)

                        if wish.dealCount > 0 {
                            Text("\(wish.dealCount) deal\(wish.dealCount == 1 ? "" : "s")")
                                .font(.caption2)
                                .foregroundColor(.wwSuccess)
                        }

                        if let by = wish.neededBy {
                            Text("by \(by)")
                                .font(.caption2)
                                .foregroundColor(.wwSlate)
                        }
                    }
                }

                Spacer()

                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.caption)
                    .foregroundColor(.wwSlate)
            }
            .wwCard()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Status pill

struct StatusPill: View {
    let status: WishStatus

    private var color: Color {
        switch status {
        case .active:    return .wwAccentSoft
        case .dealFound: return .wwSuccess
        case .purchased: return .wwSlate
        case .expired:   return .wwDanger
        }
    }

    var body: some View {
        Text(status.label)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }
}
