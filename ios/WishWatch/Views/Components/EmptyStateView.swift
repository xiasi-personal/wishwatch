import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(LinearGradient.wwPrimary)

            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundColor(.wwSnow)

            Text(subtitle)
                .font(.subheadline)
                .foregroundColor(.wwSlate)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
    }
}
