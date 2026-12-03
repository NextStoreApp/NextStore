import SwiftUI
import UIKit

extension View {
    func appAccent(on surface: UIColor = .altBackground) -> some View {
        modifier(AppAccent(surface: surface))
    }

    func appAccentFill() -> some View {
        modifier(AppAccentFill())
    }

    func appMenuBackground(hidesScrollBackground: Bool = false, lightBackground: UIColor = .settingsBackground) -> some View {
        modifier(AppMenuBackground(hidesScrollBackground: hidesScrollBackground, lightBackground: lightBackground))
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

private struct AppMenuBackground: ViewModifier {
    let hidesScrollBackground: Bool
    let lightBackground: UIColor
    #if os(iOS)
    @ObservedObject private var theme = ThemeManager.shared
    @Environment(\.colorScheme) private var colorScheme

    private var background: Color {
        guard colorScheme == .dark else { return Color(uiColor: lightBackground) }
        let oledMode: Bool
        if #available(iOS 17.0, *) {
            oledMode = theme.isOLEDModeEnabled
        } else {
            oledMode = false
        }
        return Color(uiColor: .neutralDarkBackground(oledMode: oledMode, traits: UITraitCollection(userInterfaceStyle: .dark)))
    }
    #endif

    init(hidesScrollBackground: Bool, lightBackground: UIColor) {
        self.hidesScrollBackground = hidesScrollBackground
        self.lightBackground = lightBackground
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if hidesScrollBackground {
            if #available(iOS 16.0, *) {
                content
                    .scrollContentBackground(colorScheme == .dark ? .hidden : .automatic)
                    .background((colorScheme == .dark ? background : Color.clear).ignoresSafeArea())
            } else {
                content
            }
        } else {
            content.background(background.ignoresSafeArea())
        }
        #else
        if hidesScrollBackground {
            content
        } else {
            content.background(Color(uiColor: lightBackground).ignoresSafeArea())
        }
        #endif
    }
}
