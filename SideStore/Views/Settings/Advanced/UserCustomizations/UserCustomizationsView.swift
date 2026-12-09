//
//  UserCustomizationsView.swift
//  SideStore
//
//  Created by Magesh K on 8/2/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI
import Minimuxer

struct UserCustomizationsView: View {
    @State private var selectedBackend: GatewayBackend = selectedGatewayBackendCache
    @AppStorage(#keyPath(UserDefaults.isIdleTimeoutDisableEnabled), store: .standard)
    private var isIdleTimeoutDisableEnabled = true
    @State private var customizeInfoPlist: Bool = UserDefaults.standard.customizeInfoPlist
    @State private var preferSheetForInfoPlistCustomization: Bool = UserDefaults.standard.preferSheetForInfoPlistCustomization
    @State private var customizeEntitlements: Bool = UserDefaults.standard.customizeEntitlements
    @State private var preferSheetForEntitlementsCustomization: Bool = UserDefaults.standard.preferSheetForEntitlementsCustomization
    @State private var customizeAppId: Bool = UserDefaults.standard.customizeAppId
    @State private var customizeAppIcon: Bool = UserDefaults.standard.customizeAppIcon
    @State private var customizeProvisioningProfile: Bool = UserDefaults.standard.customizeProvisioningProfile
    @State private var customizeAppExtensions: AppExtensionCustomization = UserDefaults.standard.customizeAppExtensions
    @State private var appImportSourceMode: AppImportSourceMode = UserDefaults.standard.appImportSourceMode
    @State private var isInstallConfirmationEnabled: Bool = UserDefaults.standard.isInstallConfirmationEnabled
    @State private var isClearCustomizationsOnUninstallEnabled: Bool = UserDefaults.standard.isClearCustomizationsOnUninstallEnabled
    @State private var isAutoLaunchAppAfterInstallEnabled: Bool = UserDefaults.standard.isAutoLaunchAppAfterInstallEnabled
    @State private var autoFixAppGroupIDs: Bool = UserDefaults.standard.autoFixAppGroupIDs
    @State private var preferResignedIPA: Bool = UserDefaults.standard.preferResignedIPA
    @State private var pendingPreferIPAOngoing: Bool = false
    @State private var showPreferIPAToggleAlert: Bool = false
    @State private var isExportResignedAppEnabled: Bool = UserDefaults.standard.isExportResignedAppEnabled
    @State private var enableEMPforWireguard: Bool = UserDefaults.standard.enableEMPforWireguard
    @State private var pendingEMPOption: Bool = false
    @State private var showEMPRestartConfirmation: Bool = false
    @State private var pendingBackendOption: GatewayBackend? = nil
    @State private var showBackendRestartConfirmation: Bool = false
    @State private var skipNonCopyableFiles: Bool = UserDefaults.standard.skipNonCopyableBackupFiles
    @State private var appVerificationDisabled: Bool = UserDefaults.standard.appVerificationDisabled
    @State private var isBundleIDVerificationEnabled: Bool = UserDefaults.standard.isBundleIDVerificationEnabled
    @State private var isiOSVersionVerificationEnabled: Bool = UserDefaults.standard.isiOSVersionVerificationEnabled
    @State private var isAppVersionVerificationEnabled: Bool = UserDefaults.standard.isAppVersionVerificationEnabled
    @State private var isChecksumVerificationEnabled: Bool = UserDefaults.standard.isChecksumVerificationEnabled
    @State private var isFileSizeVerificationEnabled: Bool = UserDefaults.standard.isFileSizeVerificationEnabled
    @State private var permissionCheckingDisabled: Bool = UserDefaults.standard.permissionCheckingDisabled
    @State private var isCellularRefreshEnabled: Bool = UserDefaults.standard.isCellularRefreshEnabled
    @State private var turnOnDataShortcutName: String = UserDefaults.standard.turnOnDataShortcutName
    @State private var turnOffDataShortcutName: String = UserDefaults.standard.turnOffDataShortcutName
    @State private var turnOnBaseDelayText: String = {
        let delay = CellularRefreshManager.shared.turnOnDataBaseDelayOverride ?? AppConstants.Shortcuts.defaultTurnOnDataBaseDelay
        return String(delay)
    }()
    @State private var turnOffBaseDelayText: String = {
        let delay = CellularRefreshManager.shared.turnOffDataBaseDelayOverride ?? AppConstants.Shortcuts.defaultTurnOffDataBaseDelay
        return String(delay)
    }()
    @State private var wireGuardExportURL: URL? = nil

    @State private var isFreeAccount: Bool = false

    struct EditDialogState: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let placeholder: String
        let keyboardType: UIKeyboardType
        let onSave: (String) -> Void
    }

    @State private var editDialog: EditDialogState? = nil
    @State private var editingValueText: String = ""

    var body: some View {
        SettingsForm {
            Section("INSTALL & REFRESH") {
                toggleRow(
                    title: NSLocalizedString("Disable Idle Timeout", comment: "App Options toggle"),
                    subtitle: NSLocalizedString("Keep the screen awake while installing or refreshing apps with SideStore open.", comment: "Disable Idle Timeout explanation"),
                    isOn: $isIdleTimeoutDisableEnabled
                )
            }

            // Section: SIDESIGN
            Section("SIDESIGN") {
                NavigationLink(destination: SideSignConfigurationView()) {
                    Text("SideSign Client Configuration")
                }
            }

            // Section 2: GENERAL
            generalSection

            // Section 2: APP VERIFICATION
            Section("APP VERIFICATION") {
                toggleRow(title: "Disable All Verifications", isOn: Binding(
                    get: { appVerificationDisabled },
                    set: { newValue in
                        appVerificationDisabled = newValue
                        UserDefaults.standard.appVerificationDisabled = newValue
                    }
                ))


                Group {
                    toggleRow(title: "Bundle Identifier Check", isOn: Binding(
                        get: { isBundleIDVerificationEnabled },
                        set: { newValue in
                            isBundleIDVerificationEnabled = newValue
                            UserDefaults.standard.isBundleIDVerificationEnabled = newValue
                        }
                    ))


                    toggleRow(title: "iOS Version Check", isOn: Binding(
                        get: { isiOSVersionVerificationEnabled },
                        set: { newValue in
                            isiOSVersionVerificationEnabled = newValue
                            UserDefaults.standard.isiOSVersionVerificationEnabled = newValue
                        }
                    ))


                    toggleRow(title: "App Version Check", isOn: Binding(
                        get: { isAppVersionVerificationEnabled },
                        set: { newValue in
                            isAppVersionVerificationEnabled = newValue
                            UserDefaults.standard.isAppVersionVerificationEnabled = newValue
                        }
                    ))


                    toggleRow(title: "Checksum (SHA-256) Check", isOn: Binding(
                        get: { isChecksumVerificationEnabled },
                        set: { newValue in
                            isChecksumVerificationEnabled = newValue
                            UserDefaults.standard.isChecksumVerificationEnabled = newValue
                        }
                    ))


                    toggleRow(title: "App File Size Check", isOn: Binding(
                        get: { isFileSizeVerificationEnabled },
                        set: { newValue in
                            isFileSizeVerificationEnabled = newValue
                            UserDefaults.standard.isFileSizeVerificationEnabled = newValue
                        }
                    ))


                    toggleRow(title: "Permission Checks", isOn: Binding(
                        get: { !permissionCheckingDisabled },
                        set: { newValue in
                            permissionCheckingDisabled = !newValue
                            UserDefaults.standard.permissionCheckingDisabled = !newValue
                        }
                    ))
                }
                .disabled(appVerificationDisabled)
                .opacity(appVerificationDisabled ? 0.5 : 1.0)
            }

            // Section 3: EMPROXY & WIREGUARD
            Section("EMPROXY & WIREGUARD") {
                SwiftUI.Button(action: exportWireGuardConfig) {
                    Label {
                        SettingsOptionLabel(
                            title: Text("Export WireGuard Config"),
                            detail: Text("Exports SideStore.conf to import into WireGuard VPN app")
                        )
                    } icon: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }


                toggleRow(
                    title: "EMProxy (WireGuard) Server",
                    subtitle: "Restart required to apply changes",
                    isOn: Binding(
                        get: { enableEMPforWireguard },
                        set: { newValue in
                            pendingEMPOption = newValue
                            showEMPRestartConfirmation = true
                        }
                    )
                )
            }

            // Section 4: CELLULAR REFRESH
            cellularRefreshShortcutsSection

            // Section 5: MINIMUXER BACKEND
            Section("MINIMUXER BACKEND") {
                Picker("Minimuxer Backend", selection: Binding(
                    get: { selectedBackend },
                    set: { backend in
                        guard selectedBackend != backend else { return }
                        if UserDefaults.standard.isMinimuxerBackendHotswapEnabled {
                            applyBackendChange(backend, restartRequired: false)
                        } else {
                            pendingBackendOption = backend
                            showBackendRestartConfirmation = true
                        }
                    }
                )) {
                    ForEach(GatewayBackend.allCases, id: \.self) { backend in
                        Text(backend.rawValue).tag(backend)
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .navigationTitle("App Options")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .alert("Restart Required", isPresented: $showEMPRestartConfirmation) {
            SwiftUI.Button("Restart Now", role: .destructive) {
                enableEMPforWireguard = pendingEMPOption
                UserDefaults.standard.enableEMPforWireguard = pendingEMPOption
                exit(0)
            }
            SwiftUI.Button("Cancel", role: .cancel) {}
        } message: {
            Text("Changing the EMProxy setting requires restarting SideStore. If canceled, changes will not be saved.")
        }
        .alert("Restart Required", isPresented: $showBackendRestartConfirmation) {
            SwiftUI.Button("Restart Now", role: .destructive) {
                if let newBackend = pendingBackendOption {
                    applyBackendChange(newBackend, restartRequired: true)
                }
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                pendingBackendOption = nil
            }
        } message: {
            Text("Changing the Minimuxer backend requires restarting SideStore. If canceled, changes will not be saved.")
        }
        .alert(pendingPreferIPAOngoing ? "Prefer Resigned IPA" : "Prefer App Bundle", isPresented: $showPreferIPAToggleAlert) {
            SwiftUI.Button("Switch") {
                preferResignedIPA = pendingPreferIPAOngoing
                UserDefaults.standard.preferResignedIPA = pendingPreferIPAOngoing
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                pendingPreferIPAOngoing = preferResignedIPA
            }
        } message: {
            if pendingPreferIPAOngoing {
                Text("Switching to Resigned IPA prioritizes install speed (~40% faster) by packaging an uncompressed IPA for fast transfer, but temporarily uses additional disk space during packaging.")
            } else {
                Text("Switching to App Bundle prioritizes storage efficiency by transferring the app bundle directly without packaging a temporary IPA, but transfer speeds will be noticeably slower.")
            }
        }
        .sheet(isPresented: Binding<Bool>(
            get: { wireGuardExportURL != nil },
            set: { if !$0 { wireGuardExportURL = nil } }
        )) {
            if let url = wireGuardExportURL {
                ActivityViewController(activityItems: [url])
            }
        }
        .alert(
            editDialog?.title ?? "",
            isPresented: Binding<Bool>(
                get: { editDialog != nil },
                set: { if !$0 { editDialog = nil } }
            )
        ) {
            TextField(editDialog?.placeholder ?? "", text: $editingValueText)
                #if !os(tvOS)
                .keyboardType(editDialog?.keyboardType ?? .default)
                #endif
            SwiftUI.Button("OK") {
                if let dialog = editDialog {
                    dialog.onSave(editingValueText)
                }
                editDialog = nil
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                editDialog = nil
            }
        } message: {
            Text(editDialog?.message ?? "")
        }
        .task {
            isFreeAccount = (try? await AuthManager.shared.getAuthenticatedTeam())?.type == .free
        }
    }

    private func toggleRow(title: String, subtitle: String? = nil, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            SettingsOptionLabel(title: Text(title), detail: subtitle.map { Text($0) })
        }
        .tint(.green)
    }

    private func textFieldRow(
        title: String,
        subtitle: String? = nil,
        placeholder: String,
        value: String,
        unit: String? = nil,
        onTap: @escaping () -> Void
    ) -> some View {
        let displayValue = value.isEmpty ? placeholder : unit.map { "\(value) \($0)" } ?? value
        return SwiftUI.Button(action: onTap) {
            HStack {
                SettingsOptionLabel(title: Text(title), detail: subtitle.map { Text($0) })
                Spacer()
                Text(displayValue).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var cellularRefreshShortcutsSection: some View {
        Section("CELLULAR REFRESH") {
            toggleRow(
                title: "Cellular Refresh",
                subtitle: "Automatically toggle cellular data via Shortcuts during refresh",
                isOn: Binding(
                    get: { isCellularRefreshEnabled },
                    set: { newValue in
                        isCellularRefreshEnabled = newValue
                        CellularRefreshManager.shared.setEnabled(newValue)
                    }
                )
            )


            textFieldRow(
                title: "Turn On Cellular Shortcut",
                subtitle: "Name of the shortcut in Apple Shortcuts app",
                placeholder: AppConstants.Shortcuts.defaultTurnOnDataShortcutName,
                value: turnOnDataShortcutName,
                onTap: openTurnOnShortcutDialog
            )


            textFieldRow(
                title: "Turn Off Cellular Shortcut",
                subtitle: "Name of the shortcut in Apple Shortcuts app",
                placeholder: AppConstants.Shortcuts.defaultTurnOffDataShortcutName,
                value: turnOffDataShortcutName,
                onTap: openTurnOffShortcutDialog
            )


            textFieldRow(
                title: "Turn On Base Delay",
                subtitle: "Base wait time after turning on data (seconds, ≥ 0)",
                placeholder: String(AppConstants.Shortcuts.defaultTurnOnDataBaseDelay),
                value: turnOnBaseDelayText,
                unit: "s",
                onTap: openTurnOnBaseDelayDialog
            )


            textFieldRow(
                title: "Turn Off Base Delay",
                subtitle: "Base wait time after turning off data (seconds, ≥ 0)",
                placeholder: String(AppConstants.Shortcuts.defaultTurnOffDataBaseDelay),
                value: turnOffBaseDelayText,
                unit: "s",
                onTap: openTurnOffBaseDelayDialog
            )


            SwiftUI.Button("Reset to Defaults", role: .destructive, action: resetCellularDefaults)
        }
    }

    private func openTurnOnShortcutDialog() {
        editingValueText = turnOnDataShortcutName
        editDialog = EditDialogState(
            title: "Turn On Cellular Shortcut",
            message: "Name of the shortcut in Apple Shortcuts app",
            placeholder: AppConstants.Shortcuts.defaultTurnOnDataShortcutName,
            keyboardType: .default,
            onSave: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolved = trimmed.isEmpty ? AppConstants.Shortcuts.defaultTurnOnDataShortcutName : trimmed
                let sanitized = CellularRefreshManager.sanitizeShortcutName(resolved, fallback: AppConstants.Shortcuts.defaultTurnOnDataShortcutName)
                turnOnDataShortcutName = sanitized
                CellularRefreshManager.shared.setTurnOnDataShortcutName(sanitized)
            }
        )
    }

    private func openTurnOffShortcutDialog() {
        editingValueText = turnOffDataShortcutName
        editDialog = EditDialogState(
            title: "Turn Off Cellular Shortcut",
            message: "Name of the shortcut in Apple Shortcuts app",
            placeholder: AppConstants.Shortcuts.defaultTurnOffDataShortcutName,
            keyboardType: .default,
            onSave: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                let resolved = trimmed.isEmpty ? AppConstants.Shortcuts.defaultTurnOffDataShortcutName : trimmed
                let sanitized = CellularRefreshManager.sanitizeShortcutName(resolved, fallback: AppConstants.Shortcuts.defaultTurnOffDataShortcutName)
                turnOffDataShortcutName = sanitized
                CellularRefreshManager.shared.setTurnOffDataShortcutName(sanitized)
            }
        )
    }

    private func openTurnOnBaseDelayDialog() {
        editingValueText = turnOnBaseDelayText
        editDialog = EditDialogState(
            title: "Turn On Base Delay",
            message: "Base wait time after turning on data (seconds, ≥ 0)",
            placeholder: String(AppConstants.Shortcuts.defaultTurnOnDataBaseDelay),
            keyboardType: .decimalPad,
            onSave: { newValue in
                let filtered = newValue.filter { "0123456789.".contains($0) }
                if let delay = Double(filtered), delay >= 0 {
                    turnOnBaseDelayText = String(delay)
                    CellularRefreshManager.shared.setTurnOnDataBaseDelayOverride(delay)
                } else {
                    turnOnBaseDelayText = String(AppConstants.Shortcuts.defaultTurnOnDataBaseDelay)
                    CellularRefreshManager.shared.setTurnOnDataBaseDelayOverride(nil)
                }
            }
        )
    }

    private func openTurnOffBaseDelayDialog() {
        editingValueText = turnOffBaseDelayText
        editDialog = EditDialogState(
            title: "Turn Off Base Delay",
            message: "Base wait time after turning off data (seconds, ≥ 0)",
            placeholder: String(AppConstants.Shortcuts.defaultTurnOffDataBaseDelay),
            keyboardType: .decimalPad,
            onSave: { newValue in
                let filtered = newValue.filter { "0123456789.".contains($0) }
                if let delay = Double(filtered), delay >= 0 {
                    turnOffBaseDelayText = String(delay)
                    CellularRefreshManager.shared.setTurnOffDataBaseDelayOverride(delay)
                } else {
                    turnOffBaseDelayText = String(AppConstants.Shortcuts.defaultTurnOffDataBaseDelay)
                    CellularRefreshManager.shared.setTurnOffDataBaseDelayOverride(nil)
                }
            }
        )
    }

    private func resetCellularDefaults() {
        CellularRefreshManager.shared.resetToDefaults()
        turnOnDataShortcutName = AppConstants.Shortcuts.defaultTurnOnDataShortcutName
        turnOffDataShortcutName = AppConstants.Shortcuts.defaultTurnOffDataShortcutName
        turnOnBaseDelayText = String(AppConstants.Shortcuts.defaultTurnOnDataBaseDelay)
        turnOffBaseDelayText = String(AppConstants.Shortcuts.defaultTurnOffDataBaseDelay)
    }

    private var customizeAppExtensionsBinding: Binding<AppExtensionCustomization> {
        Binding<AppExtensionCustomization>(
            get: { customizeAppExtensions },
            set: { newValue in
                customizeAppExtensions = newValue
                UserDefaults.standard.customizeAppExtensions = newValue
            }
        )
    }

    private var appImportSourceModeBinding: Binding<AppImportSourceMode> {
        Binding<AppImportSourceMode>(
            get: { appImportSourceMode },
            set: { newValue in
                appImportSourceMode = newValue
                UserDefaults.standard.appImportSourceMode = newValue
            }
        )
    }

    @ViewBuilder
    private var generalSection: some View {
        Section("GENERAL") {
            toggleRow(title: "Customize Info.plist", isOn: Binding(
                get: { customizeInfoPlist },
                set: { newValue in
                    customizeInfoPlist = newValue
                    UserDefaults.standard.customizeInfoPlist = newValue
                }
            ))


            toggleRow(title: "Customize AppID", isOn: Binding(
                get: { customizeInfoPlist ? true : customizeAppId },
                set: { newValue in
                    customizeAppId = newValue
                    UserDefaults.standard.customizeAppId = newValue
                }
            ))
            .disabled(customizeInfoPlist)
            .opacity(customizeInfoPlist ? 0.4 : 1.0)


            Picker("Customize Extensions", selection: customizeAppExtensionsBinding) {
                ForEach(AppExtensionCustomization.allCases) { (option: AppExtensionCustomization) in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.menu)


            Picker("Default Import Mode", selection: appImportSourceModeBinding) {
                ForEach(AppImportSourceMode.allCases) { (option: AppImportSourceMode) in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.menu)


            toggleRow(
                title: "Confirm App Installation",
                subtitle: "Prompt for confirmation before installing or importing an app",
                isOn: Binding(
                    get: { isInstallConfirmationEnabled },
                    set: { newValue in
                        isInstallConfirmationEnabled = newValue
                        UserDefaults.standard.isInstallConfirmationEnabled = newValue
                    }
                )
            )


            toggleRow(
                title: "Clear Customizations on Uninstall",
                subtitle: "Reset assigned profiles, custom certificates, and metadata when an app is deleted",
                isOn: Binding(
                    get: { isClearCustomizationsOnUninstallEnabled },
                    set: { newValue in
                        isClearCustomizationsOnUninstallEnabled = newValue
                        UserDefaults.standard.isClearCustomizationsOnUninstallEnabled = newValue
                    }
                )
            )


            toggleRow(
                title: "Auto-Launch App After Install",
                subtitle: "Automatically open apps after installation completes",
                isOn: Binding(
                    get: { isAutoLaunchAppAfterInstallEnabled },
                    set: { newValue in
                        isAutoLaunchAppAfterInstallEnabled = newValue
                        UserDefaults.standard.isAutoLaunchAppAfterInstallEnabled = newValue
                    }
                )
            )


            toggleRow(title: "Customize Entitlements", isOn: Binding(
                get: { customizeEntitlements },
                set: { newValue in
                    customizeEntitlements = newValue
                    UserDefaults.standard.customizeEntitlements = newValue
                }
            ))


            toggleRow(
                title: "Auto-Fix AppGroup IDs",
                subtitle: isFreeAccount ? "Required for free developer accounts" : "Automatically fix App Group casing mismatches",
                isOn: Binding(
                    get: { isFreeAccount ? true : autoFixAppGroupIDs },
                    set: { newValue in
                        guard !isFreeAccount else { return }
                        autoFixAppGroupIDs = newValue
                        UserDefaults.standard.autoFixAppGroupIDs = newValue
                    }
                )
            )
            .disabled(isFreeAccount)


            toggleRow(
                title: "Customize App Icon",
                subtitle: "Prompt to choose a custom icon before installing",
                isOn: Binding(
                    get: { customizeAppIcon },
                    set: { newValue in
                        customizeAppIcon = newValue
                        UserDefaults.standard.customizeAppIcon = newValue
                    }
                )
            )


            toggleRow(
                title: "Customize Provisioning Profile",
                subtitle: "Prompt to select a provisioning profile before installing",
                isOn: Binding(
                    get: { customizeProvisioningProfile },
                    set: { newValue in
                        customizeProvisioningProfile = newValue
                        UserDefaults.standard.customizeProvisioningProfile = newValue
                    }
                )
            )


            toggleRow(
                title: "Prefer Resigned IPA",
                subtitle: "Prefer IPA (speed) vs App (storage) efficiency",
                isOn: Binding(
                    get: { preferResignedIPA },
                    set: { newValue in
                        pendingPreferIPAOngoing = newValue
                        showPreferIPAToggleAlert = true
                    }
                )
            )


            toggleRow(title: "Export Resigned IPAs", isOn: Binding(
                get: { isExportResignedAppEnabled },
                set: { newValue in
                    isExportResignedAppEnabled = newValue
                    UserDefaults.standard.isExportResignedAppEnabled = newValue
                }
            ))


            toggleRow(title: "Skip Uncopyable Backup Files", isOn: Binding(
                get: { skipNonCopyableFiles },
                set: { newValue in
                    skipNonCopyableFiles = newValue
                    UserDefaults.standard.skipNonCopyableBackupFiles = newValue
                }
            ))


            toggleRow(
                title: "Prefer Sheet for Info.plist",
                subtitle: "Use sheet instead of dialog",
                isOn: Binding(
                    get: { preferSheetForInfoPlistCustomization },
                    set: { newValue in
                        preferSheetForInfoPlistCustomization = newValue
                        UserDefaults.standard.preferSheetForInfoPlistCustomization = newValue
                    }
                )
            )
            .disabled(!customizeInfoPlist)
            .opacity(!customizeInfoPlist ? 0.4 : 1.0)


            toggleRow(
                title: "Prefer Sheet for Entitlements",
                subtitle: "Use sheet instead of dialog",
                isOn: Binding(
                    get: { preferSheetForEntitlementsCustomization },
                    set: { newValue in
                        preferSheetForEntitlementsCustomization = newValue
                        UserDefaults.standard.preferSheetForEntitlementsCustomization = newValue
                    }
                )
            )
            .disabled(!customizeEntitlements)
            .opacity(!customizeEntitlements ? 0.4 : 1.0)
        }
    }



    private func exportWireGuardConfig() {
        guard let url = Bundle.main.url(forResource: "SideStore", withExtension: "conf") else {
            if let top = UIApplication.shared.topViewController() {
                let toastView = ToastView(text: NSLocalizedString("SideStore.conf missing!", comment: ""), detailText: "Unable to locate SideStore.conf in bundle resources.")
                toastView.show(in: top)
            }
            return
        }
        wireGuardExportURL = url
    }

    private func applyBackendChange(_ newBackend: GatewayBackend, restartRequired: Bool) {
        selectedBackend = newBackend
        selectedGatewayBackendCache = newBackend
        UserDefaults.standard.minimuxerGatewayBackend = newBackend.rawValue
        UserDefaults.standard.synchronize()
        if restartRequired {
            exit(0)
        } else {
            syncMinimuxerBackendFromUserDefaults()
        }
    }
}
