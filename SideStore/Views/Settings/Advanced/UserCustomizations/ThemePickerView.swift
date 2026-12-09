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

    private var secondaryText: Color {
        .white.opacity(colorSchemeContrast == .increased ? 1 : 0.8)
    }

    private var selectedColor: Color {
        Color(uiColor: themeManager.primaryColor)
    }

    var body: some View {
        SettingsForm(lightBackground: themeManager.settingsSurfaceColor) {
            Section("LIVE INTERFACE PREVIEW") {
                preview
                    .accessibilityHidden(true)
            }

            #if os(iOS)
            if #available(iOS 17.0, *) {
                Section {
                    Toggle(isOn: Binding(get: { themeManager.isOLEDModeEnabled }, set: { themeManager.setOLEDModeEnabled($0) })) {
                        SettingsOptionLabel(title: Text("OLED Mode"), detail: Text("Use pure black backgrounds in Dark Mode."))
                    }
                }
            }
            #endif

            #if !os(tvOS)
            colorWheelSection
            #endif

            presetsSection
            metricsSection
            Section {
                SwiftUI.Button("Reset to Default") {
                    themeManager.resetToDefault()
                }
            }
        }
        .appAccent(on: themeManager.settingsSurfaceColor)
        .navigationTitle("Theme Manager")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var preview: some View {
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
        .padding(.vertical, 10)
    }

    #if !os(tvOS)
    private var colorWheelSection: some View {
        Section("COLOR SELECTION & WHEEL") {
            ColorPicker(
                "Full Spectrum Color Wheel",
                selection: Binding(
                    get: { selectedColor },
                    set: { themeManager.setCustomColor(UIColor($0)) }
                ),
                supportsOpacity: false
            )
        }
    }
    #endif

    private var presetsSection: some View {
        Section("PRESET THEMES") {
            presetRow(
                title: Text("Default (SideStore Purple)"),
                hex: "#\(UIColor.defaultAltPrimary.hexString)",
                color: .defaultAltPrimary,
                isSelected: themeManager.customColor == nil
            ) {
                themeManager.resetToDefault()
            }

            ForEach(ThemePreset.presets) { preset in
                presetRow(
                    title: Text(preset.name),
                    hex: preset.hex,
                    color: preset.color,
                    isSelected: themeManager.customColor?.hexString == String(preset.hex.dropFirst())
                ) {
                    themeManager.setCustomColor(preset.color)
                }
            }
        }
    }

    private func presetRow(title: Text, hex: String, color: UIColor, isSelected: Bool, action: @escaping () -> Void) -> some View {
        SwiftUI.Button(action: action) {
            HStack {
                Circle()
                    .fill(Color(uiColor: color))
                    .frame(width: 24, height: 24)
                    .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))

                title.foregroundStyle(.primary)
                Spacer()

                if !dynamicTypeSize.isAccessibilitySize {
                    Text(hex)
                        .font(.footnote.monospaced())
                        .foregroundColor(secondaryText)
                }

                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var metricsSection: some View {
        let uiColor = themeManager.primaryColor
        let rgb = uiColor.rgbComponents
        let hsl = uiColor.hslComponents

        return Section("PRECISE COLOR METRICS") {
            metricRow(label: "HEX Code", value: "#\(uiColor.hexString)")
            metricRow(label: "RGB Format", value: "R: \(rgb.r)  G: \(rgb.g)  B: \(rgb.b)")
            metricRow(label: "HSL Format", value: "H: \(hsl.h)°  S: \(hsl.s)%  L: \(hsl.l)%")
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
        .accessibilityElement(children: .combine)
    }
}
