import SwiftUI

struct SavingsRingView: View {
    let saved: Double
    let target: Double

    @State private var animatedProgress: Double = 0

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(saved / target, 1.0)
    }

    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(Color.wwSlate.opacity(0.2), lineWidth: 14)

            // Animated progress ring
            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    AngularGradient(
                        colors: [.wwAccent, .wwSuccess, .wwAccent],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            // Inner glow
            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    Color.wwSuccess.opacity(0.3),
                    style: StrokeStyle(lineWidth: 24, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .blur(radius: 8)

            // Center icon
            VStack(spacing: 2) {
                Image(systemName: "dollarsign.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(LinearGradient.wwSuccessGrad)
                Text("\(Int(progress * 100))%")
                    .font(.caption2.bold())
                    .foregroundColor(.wwSlate)
            }
        }
        .padding(10)
        .onAppear {
            withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
                animatedProgress = progress
            }
        }
        .onChange(of: saved) {
            withAnimation(.easeOut(duration: 0.6)) {
                animatedProgress = progress
            }
        }
    }
}
