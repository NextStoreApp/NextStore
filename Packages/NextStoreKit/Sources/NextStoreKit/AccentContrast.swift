import Foundation

public enum AccentContrast {
    public typealias RGB = (red: Double, green: Double, blue: Double)

    /// Returns whether black provides at least as much WCAG contrast as white on an opaque sRGB fill.
    public static func prefersDarkForeground(red: Double, green: Double, blue: Double) -> Bool {
        let background = luminance((red, green, blue))
        return contrast(0, background) >= contrast(1, background)
    }

    /// Preserves the accent when readable, otherwise blends it toward the higher-contrast endpoint.
    public static func readableForeground(_ accent: RGB, on background: RGB) -> RGB {
        let background = luminance(background)
        guard contrast(luminance(accent), background) < 4.5 else { return accent }

        let endpoint = contrast(0, background) >= contrast(1, background) ? 0.0 : 1.0
        func blend(_ fraction: Double) -> RGB {
            (accent.red + (endpoint - accent.red) * fraction,
             accent.green + (endpoint - accent.green) * fraction,
             accent.blue + (endpoint - accent.blue) * fraction)
        }

        var lower = 0.0
        var upper = 1.0
        for _ in 0..<12 {
            let midpoint = (lower + upper) / 2
            if contrast(luminance(blend(midpoint)), background) >= 4.5 {
                upper = midpoint
            } else {
                lower = midpoint
            }
        }
        return blend(upper)
    }

    private static func luminance(_ rgb: RGB) -> Double {
        func linear(_ component: Double) -> Double {
            let value = min(max(component, 0), 1)
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(rgb.red) + 0.7152 * linear(rgb.green) + 0.0722 * linear(rgb.blue)
    }

    private static func contrast(_ a: Double, _ b: Double) -> Double {
        (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}
