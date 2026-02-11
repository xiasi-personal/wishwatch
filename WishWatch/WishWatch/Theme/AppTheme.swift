import SwiftUI

// MARK: - Colour palette

extension Color {
    static let wwBackground   = Color(red: 0.06, green: 0.09, blue: 0.16)   // #0f172a
    static let wwSurface      = Color(red: 0.07, green: 0.10, blue: 0.20)   // #111933
    static let wwCard         = Color(red: 0.10, green: 0.13, blue: 0.23)   // #19213b
    static let wwAccent       = Color(red: 0.49, green: 0.23, blue: 0.93)   // #7c3aed
    static let wwAccentSoft   = Color(red: 0.77, green: 0.71, blue: 0.99)   // #c4b5fd
    static let wwSuccess      = Color(red: 0.06, green: 0.73, blue: 0.51)   // #10b981
    static let wwWarning      = Color(red: 0.96, green: 0.62, blue: 0.04)   // #f59e0b
    static let wwSnow         = Color(red: 0.97, green: 0.98, blue: 0.99)   // #f8fafc
    static let wwCloud        = Color(red: 0.89, green: 0.91, blue: 0.94)   // #e2e8f0
    static let wwSlate        = Color(red: 0.40, green: 0.45, blue: 0.53)   // #667085
    static let wwDanger       = Color(red: 0.94, green: 0.27, blue: 0.27)   // #ef4444
}

// MARK: - Gradients

extension LinearGradient {
    static let wwPrimary = LinearGradient(
        colors: [Color.wwAccent, Color(red: 0.56, green: 0.26, blue: 1.0)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let wwBackground = LinearGradient(
        colors: [Color.wwBackground, Color(red: 0.04, green: 0.07, blue: 0.13)],
        startPoint: .top,
        endPoint: .bottom
    )
    static let wwSuccessGrad = LinearGradient(
        colors: [Color.wwSuccess, Color(red: 0.04, green: 0.55, blue: 0.45)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Reusable styles

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color.wwCard)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
    }
}

extension View {
    func wwCard() -> some View {
        modifier(CardModifier())
    }
}
