import SwiftUI
import UIKit

extension View {
    func appAccent(on surface: UIColor = .altBackground) -> some View {
        modifier(AppAccent(surface: surface))
    }

    func appAccentFill() -> some View {
        modifier(AppAccentFill())
    }
}

private struct AppAccent: ViewModifier {
    @ObservedObject private var theme = ThemeManager.shared
    let surface: UIColor

    init(surface: UIColor) {
        self.surface = surface
    }

    func body(content: Content) -> some View {
        let accent = Color(uiColor: theme.primaryColor.readableAccent(on: surface))
        return content
            .accentColor(accent) // Existing Color.accentColor values read this environment.
            .tint(accent)
    }
}

private struct AppAccentFill: ViewModifier {
    @ObservedObject private var theme = ThemeManager.shared

    func body(content: Content) -> some View {
        let accent = theme.primaryColor
        return content
            .foregroundColor(Color(uiColor: accent.contrastingForeground))
            .background(Color(uiColor: accent))
    }
}
