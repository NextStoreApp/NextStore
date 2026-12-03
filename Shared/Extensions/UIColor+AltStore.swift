//
//  UIColor+AltStore.swift
//  AltStore
//
//  Created by Riley Testut on 5/9/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit

#if os(iOS)
@available(iOS 17.0, *)
struct OLEDModeTrait: UITraitDefinition {
    static let defaultValue = false
    static let affectsColorAppearance = true
}
#endif

public extension UIColor
{
    private static func namedColor(_ name: String) -> UIColor? {
        return UIColor(named: name, in: .main, compatibleWith: nil)
    }

    static var altPrimary: UIColor {
        #if WIDGET_EXTENSION
        return defaultAltPrimary
        #else
        return ThemeManager.shared.primaryColor
        #endif
    }
    static let defaultAltPrimary = namedColor("Primary")!
    static let deltaPrimary = namedColor("DeltaPrimary")
    static let clipPrimary = namedColor("ClipPrimary")
    
    static let refreshRed = namedColor("RefreshRed")!
    static let refreshOrange = namedColor("RefreshOrange")!
    static let refreshYellow = namedColor("RefreshYellow")!
    static let refreshGreen = namedColor("RefreshGreen")!

    private static let defaultAltBackground = namedColor("Background")!
    static let altBackground = neutralBackground(light: defaultAltBackground)
    static let settingsMenuBackground = neutralBackground(light: .settingsBackground)
    #if os(iOS)
    static let legacySettingsMenuBackground = neutralBackground(light: neutralDarkBackground(oledMode: false, traits: UITraitCollection(userInterfaceStyle: .dark)))
    #endif

    static func neutralDarkBackground(oledMode: Bool, traits: UITraitCollection) -> UIColor {
        oledMode ? .black : defaultAltBackground.resolvedColor(with: traits)
    }

    private static func neutralBackground(light: UIColor) -> UIColor {
        #if os(iOS)
        return UIColor { traits in
            guard traits.userInterfaceStyle == .dark else { return light.resolvedColor(with: traits) }
            let oledMode: Bool
            if #available(iOS 17.0, *) {
                oledMode = traits[OLEDModeTrait.self]
            } else {
                oledMode = false
            }
            return neutralDarkBackground(oledMode: oledMode, traits: traits)
        }
        #else
        return light
        #endif
    }

    static var settingsBackground: UIColor {
        return namedColor("SettingsBackground")!
    }

    static var settingsHighlighted: UIColor {
        return namedColor("SettingsHighlighted")!
    }

    static let altInvertedPrimary = namedColor("SettingsHighlighted")!
}

public extension UIColor
{
    private static let brightnessMaxThreshold = 0.85
    private static let brightnessMinThreshold = 0.35

    private static let saturationBrightnessThreshold = 0.5

    var adjustedForDisplay: UIColor {
        guard self.isTooBright || self.isTooDark else { return self }

        return UIColor { traits in
            var hue: CGFloat = 0
            var saturation: CGFloat = 0
            var brightness: CGFloat = 0
            guard self.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: nil) else { return self }

            brightness = min(brightness, UIColor.brightnessMaxThreshold)

            if traits.userInterfaceStyle == .dark
            {
                // Only raise brightness when in dark mode.
                brightness = max(brightness, UIColor.brightnessMinThreshold)
            }

            let color = UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1.0)
            return color
        }
    }

    var isTooBright: Bool {
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0

        guard self.getHue(nil, saturation: &saturation, brightness: &brightness, alpha: nil) else { return false }

        let isTooBright = (brightness >= UIColor.brightnessMaxThreshold && saturation <= UIColor.saturationBrightnessThreshold)
        return isTooBright
    }

    var isTooDark: Bool {
        var brightness: CGFloat = 0
        guard self.getHue(nil, saturation: nil, brightness: &brightness, alpha: nil) else { return false }

        let isTooDark = brightness <= UIColor.brightnessMinThreshold
        return isTooDark
    }
}
