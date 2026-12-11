import SwiftUI

// MARK: - App Theme

struct AppTheme {
    // Colors
    static let primaryColor = Color.purple
    static let secondaryColor = Color.blue
    static let accentColor = Color.orange
    static let backgroundColor = Color(.systemBackground)
    static let cardBackground = Color(.systemGray6)
    
    // Typography
    static let titleFont = Font.title.bold()
    static let headlineFont = Font.headline
    static let bodyFont = Font.body
    static let captionFont = Font.caption
    
    // Spacing
    static let padding: CGFloat = 16
    static let cornerRadius: CGFloat = 12
    static let cardCornerRadius: CGFloat = 16
    
    // Shadows
    static let cardShadow = Shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
}

// MARK: - Shadow Helper

struct Shadow {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - View Modifiers

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(AppTheme.cardBackground)
            .cornerRadius(AppTheme.cardCornerRadius)
            .shadow(
                color: AppTheme.cardShadow.color,
                radius: AppTheme.cardShadow.radius,
                x: AppTheme.cardShadow.x,
                y: AppTheme.cardShadow.y
            )
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}

