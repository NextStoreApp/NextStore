import SwiftUI
import UIKit

extension View {
    func appAccent(on surface: UIColor = .altBackground) -> some View {
        modifier(AppAccent(surface: surface))
    }

    func appAccentFill() -> some View {
        modifier(AppAccentFill())
    }

    func appMenuBackground(hidesScrollBackground: Bool = false, lightBackground: UIColor = .settingsBackground, keepsLightBackground: Bool = false) -> some View {
        modifier(AppMenuBackground(hidesScrollBackground: hidesScrollBackground, lightBackground: lightBackground, keepsLightBackground: keepsLightBackground))
    }
}

struct SettingsForm<Content: View>: View {
    private let lightBackground: UIColor
    private let content: Content

    init(lightBackground: UIColor = .settingsBackground, @ViewBuilder content: () -> Content) {
        self.lightBackground = lightBackground
        self.content = content()
    }

    var body: some View {
        Form { content }
            #if os(iOS)
            .environment(\.colorScheme, .dark)
            .appMenuBackground(hidesScrollBackground: true, lightBackground: lightBackground, keepsLightBackground: true)
            #endif
    }
}

struct SettingsOptionLabel: View {
    let title: Text
    var detail: Text?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            title
            if let detail {
                detail.font(.footnote).foregroundStyle(.secondary)
            }
        }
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
            .foregroundColor(.white)
            .background(Color(uiColor: accent))
    }
}

private struct AppMenuBackground: ViewModifier {
    let hidesScrollBackground: Bool
    let lightBackground: UIColor
    let keepsLightBackground: Bool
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

    init(hidesScrollBackground: Bool, lightBackground: UIColor, keepsLightBackground: Bool) {
        self.hidesScrollBackground = hidesScrollBackground
        self.lightBackground = lightBackground
        self.keepsLightBackground = keepsLightBackground
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if hidesScrollBackground {
            if #available(iOS 16.0, *) {
                let usesCustomBackground = colorScheme == .dark || keepsLightBackground
                content
                    .scrollContentBackground(usesCustomBackground ? .hidden : .automatic)
                    .background((usesCustomBackground ? background : .clear).ignoresSafeArea())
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
