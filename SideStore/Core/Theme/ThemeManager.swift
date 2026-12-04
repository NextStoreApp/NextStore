//
//  ThemeManager.swift
//  SideStore
//
//  Created by Magesh K on 9/8/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import UIKit
import Combine
import NextStoreKit

public struct ThemePreset: Identifiable, Equatable {
    public let id: String
    public let name: String
    public let hex: String
    
    public var color: UIColor {
        UIColor(hex: hex) ?? .defaultAltPrimary
    }
    
    public static let presets: [ThemePreset] = [
        ThemePreset(id: "classic", name: "SideStore Teal", hex: "#19D3B5"),
        ThemePreset(id: "neonViolet", name: "Neon Violet", hex: "#8B5CF6"),
        ThemePreset(id: "sunsetCrimson", name: "Sunset Crimson", hex: "#EF4444"),
        ThemePreset(id: "sapphireBlue", name: "Sapphire Blue", hex: "#3B82F6"),
        ThemePreset(id: "cyberpunkGold", name: "Cyberpunk Gold", hex: "#F59E0B"),
        ThemePreset(id: "emeraldMint", name: "Emerald Mint", hex: "#10B981"),
        ThemePreset(id: "electricPink", name: "Electric Pink", hex: "#EC4899")
    ]
}

public final class ThemeManager: ObservableObject {
    public static let shared = ThemeManager()
    public static let themeDidChangeNotification = Notification.Name("SideStoreThemeDidChangeNotification")

    private static let userDefaultsKey = "userCustomThemeHex"

    @Published public private(set) var customColor: UIColor?

    #if os(iOS)
    private static let oledModeKey = "oledModeEnabled"
    @Published private(set) var isOLEDModeEnabled = UserDefaults.standard.bool(forKey: ThemeManager.oledModeKey)

    @available(iOS 17.0, *)
    @MainActor
    func setOLEDModeEnabled(_ enabled: Bool) {
        guard isOLEDModeEnabled != enabled else { return }
        UserDefaults.standard.set(enabled, forKey: Self.oledModeKey)
        isOLEDModeEnabled = enabled
        guard let application = UIApplication.alt_shared else { return }
        for case let scene as UIWindowScene in application.connectedScenes {
            scene.traitOverrides[OLEDModeTrait.self] = enabled
        }
    }

    @available(iOS 17.0, *)
    @MainActor
    func applySettingsInterfaceLevel(to navigationController: UINavigationController) {
        let applyLevel = { (controller: UINavigationController) in
            controller.traitOverrides.userInterfaceLevel = controller.traitCollection[OLEDModeTrait.self] ? .base : .elevated
        }
        applyLevel(navigationController)
        navigationController.registerForTraitChanges([OLEDModeTrait.self]) { (controller: UINavigationController, _: UITraitCollection) in
            applyLevel(controller)
        }
    }

    @MainActor
    func settingsNavigationAppearance() -> UINavigationBarAppearance {
        let appearance = UINavigationBarAppearance()
        if #available(iOS 26.0, *) {
            appearance.configureWithDefaultBackground()
        } else {
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = settingsSurfaceColor
        }
        appearance.shadowColor = nil
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        return appearance
    }
    #endif

    public var primaryColor: UIColor { customColor ?? .defaultAltPrimary }
    var settingsSurfaceColor: UIColor {
        #if os(iOS)
        return .legacySettingsMenuBackground
        #else
        return .settingsBackground
        #endif
    }

    var settingsSolidRowColor: UIColor {
        #if os(iOS)
        return .legacySettingsMenuRowBackground
        #else
        return .settingsHighlighted
        #endif
    }

    private init() {
        self.customColor = UserDefaults.standard.string(forKey: Self.userDefaultsKey).flatMap { UIColor(hex: $0) }
    }

    public func setCustomColor(_ color: UIColor) {
        guard let components = color.themeSRGBComponents else { return }
        let opaqueColor = UIColor(red: components[0], green: components[1], blue: components[2], alpha: 1)
        let hex = opaqueColor.hexString
        guard customColor?.hexString != hex, let storedColor = UIColor(hex: hex) else { return }
        UserDefaults.standard.set(hex, forKey: Self.userDefaultsKey)
        self.customColor = storedColor
        self.applyPrimaryColor()
    }

    public func resetToDefault() {
        UserDefaults.standard.removeObject(forKey: Self.userDefaultsKey)
        guard customColor != nil else { return }
        self.customColor = nil
        self.applyPrimaryColor()
    }

    private func applyPrimaryColor() {
        DispatchQueue.main.async {
            let accent = self.primaryColor
            let tint = accent.readableAccent(on: .altBackground)
            if let application = UIApplication.alt_shared {
                for case let scene as UIWindowScene in application.connectedScenes {
                    for window in scene.windows {
                        window.tintColor = tint
                    }
                }
            }
            NotificationCenter.default.post(name: Self.themeDidChangeNotification, object: accent)
        }
    }
}

private extension UIColor {
    var themeSRGBComponents: [CGFloat]? {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let components = cgColor.converted(to: colorSpace, intent: .relativeColorimetric, options: nil)?.components,
              components.count == 4 else { return nil }
        return components
    }
}

extension UIColor {
    var contrastingForeground: UIColor {
        UIColor { traits in
            guard let rgb = self.resolvedColor(with: traits).themeSRGBComponents else { return .white }
            return AccentContrast.prefersDarkForeground(red: Double(rgb[0]), green: Double(rgb[1]), blue: Double(rgb[2])) ? .black : .white
        }
    }

    func readableAccent(on background: UIColor) -> UIColor {
        UIColor { traits in
            let accent = self.resolvedColor(with: traits)
            let surface = background.resolvedColor(with: traits)
            guard let rgb = accent.themeSRGBComponents, let bg = surface.themeSRGBComponents else { return accent }
            let adjusted = AccentContrast.readableForeground(
                (Double(rgb[0]), Double(rgb[1]), Double(rgb[2])),
                on: (Double(bg[0]), Double(bg[1]), Double(bg[2]))
            )
            return UIColor(red: CGFloat(adjusted.red), green: CGFloat(adjusted.green), blue: CGFloat(adjusted.blue), alpha: 1)
        }
    }
}

public extension UIColor {
    convenience init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if hexSanitized.hasPrefix("#") {
            hexSanitized.remove(at: hexSanitized.startIndex)
        }

        var rgbValue: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&rgbValue) else { return nil }

        let r, g, b, a: CGFloat
        if hexSanitized.count == 6 {
            r = CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0
            g = CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0
            b = CGFloat(rgbValue & 0x0000FF) / 255.0
            a = 1.0
        } else if hexSanitized.count == 8 {
            r = CGFloat((rgbValue & 0xFF000000) >> 24) / 255.0
            g = CGFloat((rgbValue & 0x00FF0000) >> 16) / 255.0
            b = CGFloat((rgbValue & 0x0000FF00) >> 8) / 255.0
            a = CGFloat(rgbValue & 0x000000FF) / 255.0
        } else {
            return nil
        }

        self.init(red: r, green: g, blue: b, alpha: a)
    }

    var rgbComponents: (r: Int, g: Int, b: Int) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Int(r * 255), Int(g * 255), Int(b * 255))
    }

    var hslComponents: (h: Int, s: Int, l: Int) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)

        let maxVal = max(r, max(g, b))
        let minVal = min(r, min(g, b))
        let delta = maxVal - minVal

        var h: CGFloat = 0
        var s: CGFloat = 0
        let l: CGFloat = (maxVal + minVal) / 2.0

        if delta != 0 {
            s = l > 0.5 ? delta / (2.0 - maxVal - minVal) : delta / (maxVal + minVal)

            if maxVal == r {
                h = (g - b) / delta + (g < b ? 6 : 0)
            } else if maxVal == g {
                h = (b - r) / delta + 2
            } else {
                h = (r - g) / delta + 4
            }
            h /= 6.0
        }

        return (Int(h * 360), Int(s * 100), Int(l * 100))
    }
}
