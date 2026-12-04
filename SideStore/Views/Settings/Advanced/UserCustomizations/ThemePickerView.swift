//
//  ThemePickerView.swift
//  SideStore
//
//  Created by Magesh K on 9/8/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI

struct ThemePickerView: View {
    @ObservedObject private var themeManager = ThemeManager.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    private var settingsRowBackground: Color {
        #if os(iOS)
        let oledMode = colorScheme == .dark && themeManager.isOLEDModeEnabled
        return Color(uiColor: .neutralDarkRowBackground(.secondarySystemGroupedBackground, oledMode: oledMode))
        #else
        if reduceTransparency || colorSchemeContrast == .increased {
            return Color(uiColor: themeManager.settingsSolidRowColor)
        }
        return .white.opacity(0.15)
        #endif
    }

    private var settingsDivider: Color {
        .white.opacity(colorSchemeContrast == .increased ? 0.55 : 0.22)
    }

    private var secondaryText: Color {
        .white.opacity(colorSchemeContrast == .increased ? 1 : 0.8)
    }

    private var selectedColor: Color {
        Color(uiColor: themeManager.primaryColor)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Section 1: LIVE INTERFACE PREVIEW
                previewSection
                    .accessibilityHidden(true)

                #if os(iOS)
                if #available(iOS 17.0, *) {
                    Toggle(isOn: Binding(get: { themeManager.isOLEDModeEnabled }, set: { themeManager.setOLEDModeEnabled($0) })) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("OLED Mode").foregroundColor(.white)
                            Text("Use pure black backgrounds in Dark Mode.")
                                .font(.footnote)
                                .foregroundColor(secondaryText)
                        }
                    }
                    .padding(16)
                    .background(settingsRowBackground)
                    .cornerRadius(14)
                }
                #endif

                // Section 2: FULL SPECTRUM COLOR WHEEL & SELECTION
                #if !os(tvOS)
                colorWheelSection
                #endif

                // Section 3: PRESET THEME PALETTES
                presetsSection

                // Section 4: PRECISE COLOR METRICS
                metricsSection

                // Section 5: RESET BUTTON
                resetButtonSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .appMenuBackground(lightBackground: themeManager.settingsSurfaceColor)
        .appAccent(on: themeManager.settingsSurfaceColor)
        .navigationTitle("Theme Manager")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LIVE INTERFACE PREVIEW")
                .font(.footnote.weight(.semibold))
                .foregroundColor(secondaryText)
                .padding(.horizontal, 16)
            
            VStack(spacing: 16) {
                adaptiveRow {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SideStore")
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("v0.6.0 • Installed")
                            .font(.footnote.weight(.medium))
                            .foregroundColor(secondaryText)
                    }
                } trailing: {
                    // Mock Pill Button
                    Text("7 DAYS")
                        .font(.footnote.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(selectedColor)
                        .cornerRadius(16)
                }
                
                // Mock Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.2))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(selectedColor)
                            .frame(width: geo.size.width * 0.7)
                    }
                }
                .frame(height: 6)
                
                HStack {
                    Text("Active Theme Accent")
                        .font(.footnote.weight(.medium))
                        .foregroundColor(secondaryText)
                    Spacer()
                    Circle()
                        .fill(selectedColor)
                        .frame(width: 14, height: 14)
                }
            }
            .padding(16)
            .background(settingsRowBackground)
            .cornerRadius(14)
        }
    }

    #if !os(tvOS)
    private var colorWheelSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("COLOR SELECTION & WHEEL")
                .font(.footnote.weight(.semibold))
                .foregroundColor(secondaryText)
                .padding(.horizontal, 16)

            VStack(spacing: 0) {
                HStack {
                    Text("Full Spectrum Color Wheel")
                        .font(.body.bold())
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityHidden(true)
                    Spacer()
                    ColorPicker(
                        "Full Spectrum Color Wheel",
                        selection: Binding(
                            get: { selectedColor },
                            set: { themeManager.setCustomColor(UIColor($0)) }
                        ),
                        supportsOpacity: false
                    )
                    .labelsHidden()
                    .accessibilityLabel(Text("Full Spectrum Color Wheel"))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(settingsRowBackground)
            .cornerRadius(14)
        }
    }
    #endif

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PRESET THEMES")
                .font(.footnote.weight(.semibold))
                .foregroundColor(secondaryText)
                .padding(.horizontal, 16)

            VStack(spacing: 0) {
                presetRow(
                    title: Text("Default (SideStore Purple)"),
                    hex: "#\(UIColor.defaultAltPrimary.hexString)",
                    color: .defaultAltPrimary,
                    isSelected: themeManager.customColor == nil,
                    isLast: false
                ) {
                    themeManager.resetToDefault()
                }

                let presets = ThemePreset.presets
                ForEach(0..<presets.count, id: \.self) { index in
                    let preset = presets[index]
                    presetRow(
                        title: Text(preset.name),
                        hex: preset.hex,
                        color: preset.color,
                        isSelected: themeManager.customColor?.hexString == String(preset.hex.dropFirst()),
                        isLast: index == presets.count - 1
                    ) {
                        themeManager.setCustomColor(preset.color)
                    }
                }
            }
            .background(settingsRowBackground)
            .cornerRadius(14)
        }
    }

    private func presetRow(title: Text, hex: String, color: UIColor, isSelected: Bool, isLast: Bool, action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            SwiftUI.Button(action: action) {
                HStack {
                    Circle()
                        .fill(Color(uiColor: color))
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                        )

                    title
                        .font(.body.weight(.semibold))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 8)

                    Spacer()

                    if !dynamicTypeSize.isAccessibilitySize {
                        Text(hex)
                            .font(.footnote.monospaced())
                            .foregroundColor(secondaryText)
                    }

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.leading, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .accessibilityLabel(title)
            .accessibilityAddTraits(isSelected ? .isSelected : [])

            if !isLast {
                Rectangle()
                    .fill(settingsDivider)
                    .frame(height: 0.5)
                    .padding(.horizontal, 16)
            }
        }
    }

    private var metricsSection: some View {
        let uiColor = themeManager.primaryColor
        let rgb = uiColor.rgbComponents
        let hsl = uiColor.hslComponents

        return VStack(alignment: .leading, spacing: 8) {
            Text("PRECISE COLOR METRICS")
                .font(.footnote.weight(.semibold))
                .foregroundColor(secondaryText)
                .padding(.horizontal, 16)

            VStack(spacing: 0) {
                metricRow(label: "HEX Code", value: "#\(uiColor.hexString)")
                Rectangle().fill(settingsDivider).frame(height: 0.5).padding(.horizontal, 16)
                metricRow(label: "RGB Format", value: "R: \(rgb.r)  G: \(rgb.g)  B: \(rgb.b)")
                Rectangle().fill(settingsDivider).frame(height: 0.5).padding(.horizontal, 16)
                metricRow(label: "HSL Format", value: "H: \(hsl.h)°  S: \(hsl.s)%  L: \(hsl.l)%")
            }
            .background(settingsRowBackground)
            .cornerRadius(14)
        }
    }

    private var resetButtonSection: some View {
        SwiftUI.Button(action: {
            themeManager.resetToDefault()
        }) {
            HStack {
                Spacer()
                Text("Reset to Default")
                    .font(.body.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.vertical, 14)
            .background(settingsRowBackground)
            .cornerRadius(14)
        }
    }

    @ViewBuilder
    private func adaptiveRow<Leading: View, Trailing: View>(
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                leading()
                trailing()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack {
                leading()
                Spacer()
                trailing()
            }
        }
    }

    private func metricRow(label: String, value: String) -> some View {
        adaptiveRow {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundColor(secondaryText)
        } trailing: {
            Text(value)
                .font(.subheadline.weight(.semibold).monospaced())
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
