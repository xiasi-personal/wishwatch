import SwiftUI

struct DealCard: View {
    let deal: Deal
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(deal.title)
                        .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundColor(.wwSnow)
                        .lineLimit(2)

                    Text(deal.retailer)
                        .font(.caption2)
                        .foregroundColor(.wwSlate)
                }

                Spacer()

                // Discount badge
                Text(String(format: "-%.0f%%", deal.discountPct))
                    .font(.system(size: compact ? 11 : 13, weight: .bold, design: .rounded))
                    .foregroundColor(.wwSuccess)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.wwSuccess.opacity(0.15))
                    .clipShape(Capsule())
            }

            // Price row
            HStack(spacing: 12) {
                Text(String(format: "$%.2f", deal.salePrice))
                    .font(.system(size: compact ? 16 : 20, weight: .bold, design: .rounded))
                    .foregroundColor(.wwSnow)

                Text(String(format: "$%.2f", deal.originalPrice))
                    .font(.caption)
                    .strikethrough()
                    .foregroundColor(.wwSlate)

                Spacer()

                // ML confidence
                HStack(spacing: 4) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 10))
                    Text("\(Int(deal.similarityScore * 100))% match")
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundColor(.wwAccentSoft)
            }

            // Open link
            if !compact {
                Button {
                    if let url = URL(string: deal.url) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("View deal")
                            .font(.caption.weight(.semibold))
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(.wwAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.wwAccent.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
        }
        .wwCard()
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.wwAccent.opacity(0.3), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}
