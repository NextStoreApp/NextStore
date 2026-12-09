//
//  AnisetteSettingsView.swift
//  SideStore
//
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI
import UIKit

struct AnisetteSettingsView: View {
    @State private var useOnDeviceAnisette: Bool = UserDefaults.standard.useOnDeviceAnisette
    @State private var showAnisetteRestartConfirmation: Bool = false
    private let showServers: () -> Void

    init(showServers: @escaping () -> Void) {
        self.showServers = showServers
    }

    var body: some View {
        SettingsForm {
            Section("ANISETTE") {
                Toggle(isOn: Binding(
                    get: { useOnDeviceAnisette },
                    set: { newValue in
                        useOnDeviceAnisette = newValue
                        showAnisetteRestartConfirmation = true
                    }
                )) {
                    SettingsOptionLabel(
                        title: Text("On-Device Anisette"),
                        detail: Text("Apple currently rejects on-device anisette (error -80046). Keep this off unless a fix is announced.")
                    )
                }
                .tint(.green)

                if !UserDefaults.standard.useOnDeviceAnisette {
                    SwiftUI.Button("Anisette Servers", action: showServers)
                }

                NavigationLink("Anisette Client Configuration", destination: AnisetteDataView())

                SwiftUI.Button(role: .destructive, action: presentResetAdiDialog) {
                    Label {
                        SettingsOptionLabel(
                            title: Text("Reset adi.pb"),
                            detail: Text("Clear local Anisette provisioning data from Keychain")
                        )
                    } icon: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .navigationTitle("Anisette")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .alert("Restart Required", isPresented: $showAnisetteRestartConfirmation) {
            SwiftUI.Button("Restart Now", role: .destructive) {
                Task {
                    await AuthManager.shared.signOut(keepCertificate: true, keepAnisetteData: false)
                    UserDefaults.standard.useOnDeviceAnisette = useOnDeviceAnisette
                    exit(0)
                }
            }
            SwiftUI.Button("Cancel", role: .cancel) {
                useOnDeviceAnisette = UserDefaults.standard.useOnDeviceAnisette
            }
        } message: {
            Text("Changing Anisette config will invalidate your current provisioned Anisette data and you will be signed out.\n\nThis action will require a restart, do you want to proceed?")
        }
    }

    private func presentResetAdiDialog() {
        guard let top = UIApplication.shared.topViewController() else { return }
        let alertController = UIAlertController(
            title: NSLocalizedString("Reset adi.pb", comment: ""),
            message: NSLocalizedString("This will sign you out of Apple ID in SideStore and clear the provisioned adi.pb data from your Keychain. Your active signing certificate will be preserved.", comment: ""),
            preferredStyle: .alert
        )
        let contentVC = ResetAdiAlertViewController()
        alertController.setValue(contentVC, forKey: "contentViewController")

        let cancelAction = UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel, handler: nil)
        let resetAction = UIAlertAction(title: NSLocalizedString("Reset & Sign Out", comment: ""), style: .destructive) { _ in
            let keepHeaders = contentVC.isKeepHeadersChecked
            Task {
                await AuthManager.shared.signOut(keepCertificate: true, keepAnisetteData: false, keepAnisetteHeaders: keepHeaders)
                debugLog("Reset adi.pb (keepAnisetteHeaders: \(keepHeaders)) and signed out")
                if let topVC = UIApplication.shared.topViewController() {
                    let detail = keepHeaders
                        ? NSLocalizedString("Signed out of Apple ID. You can now sign back in with fresh provisioning.", comment: "")
                        : NSLocalizedString("Signed out of Apple ID. Reset adi.pb and header configs to defaults.", comment: "")
                    ToastView(
                        text: NSLocalizedString("Cleared adi.pb!", comment: ""),
                        detailText: detail
                    ).show(in: topVC)
                }
            }
        }

        alertController.addAction(cancelAction)
        alertController.addAction(resetAction)
        top.present(alertController, animated: true, completion: nil)
    }
}
