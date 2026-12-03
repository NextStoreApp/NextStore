//
//  LaunchViewController.swift
//  AltStore
//
//  Created by Riley Testut on 7/30/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit

import SideSign
import UniformTypeIdentifiers
import CryptoKit
import SwiftUI

final class LaunchViewController: UIViewController {
    private var didStartLaunching = false
    private var didFinishLaunching = false
    private var didShowMainInterface = false
    private var retries = 0
    private let maxRetries = 3
    private var destinationViewController: TabBarController?

    override func viewDidLoad() {
        super.viewDidLoad()
        debugLog("[LaunchViewController] viewDidLoad()")

        #if os(tvOS)
        view.backgroundColor = .black
        #else
        view.backgroundColor = .altBackground
        #endif

        destinationViewController = storyboard!.instantiateViewController(withIdentifier: "tabBarController") as? TabBarController

        #if !os(tvOS)
            if !UserDefaults.standard.hasCompletedOnboarding {
                let hostingController = UIHostingController(rootView: OnboardingView { [weak self] in
                    Task { @MainActor in
                        self?.showMainInterfaceIfReady()
                    }
                })
                embed(child: hostingController)
                return
            }
        #endif
    }

    @MainActor
    private func embed(child: UIViewController) {
        child.loadViewIfNeeded()
        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        child.didMove(toParent: self)

        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didStartLaunching else { return }
        didStartLaunching = true

        let appDelegate = UIApplication.shared.delegate as? AppDelegate
        Task { [weak self] in
            await self?.runLaunchSequence(initialStart: appDelegate?.initialDatabaseStart)
        }
        Task { [weak self] in
            await self?.doPostLaunch()
        }
    }

    private func runLaunchSequence(initialStart: Task<Void, Error>? = nil) async {
        guard retries < maxRetries else { return }
        retries += 1
        do {
            if let initialStart {
                try await initialStart.value
            } else {
                try await DatabaseManager.shared.start()
            }
            finishLaunching()
        } catch {
            handleLaunchError(error) { [weak self] in
                await self?.runLaunchSequence()
            }
        }
    }

    private nonisolated func doPostLaunch() async {
        #if !targetEnvironment(simulator)
        await detectAndImportAccountFile()
        #endif
    }

    @MainActor
    func displayError(_ msg: String) {
        debugLog("[SideStore] \(msg)")
        let alert = UIAlertController(title: "Error launching SideStore", message: msg, preferredStyle: .alert)
        self.present(alert, animated: true)
    }
    
    func detectAndImportAccountFile() {
        let accountFileURL = FileManager.default.documentsDirectory.appendingPathComponent(AppConstants.accountConfigurationFileName)
        guard FileManager.default.fileExists(atPath: accountFileURL.path) else { return }
        guard let data = try? Data(contentsOf: accountFileURL) else { return }
        
        let checksum = SHA256.hash(data: data).compactMap { String(format: "%02x", $0) }.joined()
        guard checksum != UserDefaults.standard.acctFileChecksum else {
            debugLog("[LaunchViewController] Skipping import for \(accountFileURL.lastPathComponent): checksum unchanged.")
            return
        }

        let alert = ImportAccountAlertController.make(data: data, checksum: checksum, presentingViewController: self)
        self.present(alert, animated: true)
    }

    @MainActor
    func handleLaunchError(_ error: Error, retryCallback: (() async -> Void)? = nil) {
        let (title, message, extraActions) = self.parseLaunchErrorDetails(error, retryCallback: retryCallback)

        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        extraActions.forEach { alert.addAction($0) }
        alert.addAction(UIAlertAction(title: NSLocalizedString("Retry", comment: ""), style: .default) { _ in
            Task { await retryCallback?() }
        })
        present(alert, animated: true)
    }

    @MainActor
    private func parseLaunchErrorDetails(_ error: Error, retryCallback: (() async -> Void)?) -> (title: String, message: String, extraActions: [UIAlertAction]) {
        if let dbError = error as? DatabaseError {
            switch dbError {
            case .databaseDowngradeDetected(let reason):
                let resetAction = UIAlertAction(title: NSLocalizedString("Reset Database", comment: ""), style: .destructive) { [weak self] _ in
                    DatabaseManager.recreateDatabase()
                    Task {
                        await MainActor.run { self?.retries = 0 }
                        await retryCallback?()
                    }
                }
                return (
                    title: dbError.errorDescription ?? NSLocalizedString("Database Downgrade Detected", comment: ""),
                    message: reason,
                    extraActions: [resetAction]
                )
            case .missingAppGroup(let reason), .migrationFailed(let reason):
                return (
                    title: dbError.errorDescription ?? NSLocalizedString("Database Error", comment: ""),
                    message: reason,
                    extraActions: []
                )
            }
        }

        let nsError = error as NSError
        let title = nsError.userInfo[NSLocalizedFailureErrorKey] as? String ?? NSLocalizedString("Unable to Launch SideStore", comment: "")
        let desc = ([nsError.debugDescription] + nsError.underlyingErrors.map { ($0 as NSError).debugDescription }).joined(separator: "\n\n")
        return (title: title, message: desc, extraActions: [])
    }

    private func finishLaunching() {
        guard !didFinishLaunching else { return }
        didFinishLaunching = true
        showMainInterfaceIfReady()

        // Cached content is already available; reconciliation and source updates do not gate the UI.
        Task(priority: .utility) {
            await AppManager.shared.reconcileInstalledApps()
        }

        let showSourceErrors = didShowMainInterface
        AppManager.shared.updateAllSources { [weak self] result in
            guard showSourceErrors, let destination = self?.destinationViewController,
                  case .failure(let error) = result else { return }
            debugLog("Failed to update sources on launch. \(error.localizedDescription)")

            let errorDesc = ErrorProcessing(.fullError).getDescription(error: error as NSError)
            debugLog("Failed to update sources on launch. \(errorDesc)")

            let toastView = ToastView(text: NSLocalizedString("Some sources were unable to load", comment: ""), detailText: nil)
            toastView.addTarget(destination, action: #selector(TabBarController.presentSources), for: .touchUpInside)
            toastView.show(in: destination.selectedViewController ?? destination)
        }
        updateKnownSources()
    }

    private func showMainInterfaceIfReady() {
        guard didFinishLaunching, !didShowMainInterface, let destination = destinationViewController else { return }
        #if !os(tvOS)
        guard UserDefaults.standard.hasCompletedOnboarding else { return }
        #endif
        didShowMainInterface = true

        embed(child: destination)
        for child in children where child !== destination {
            child.willMove(toParent: nil)
            child.view.removeFromSuperview()
            child.removeFromParent()
        }

        // Wait for the prompt decisions, not before showing the main interface.
        let bootTask = (UIApplication.shared.delegate as? AppDelegate)?.bootTask
        Task { [weak self] in
            await bootTask?.value
            guard let self, self.view.window != nil else { return }
            if AppBootManager.shared.needsPairingPrompt {
                await AppBootManager.shared.promptForPairing(on: self)
            }
            if AppBootManager.shared.needsSideJITPrompt {
                SideJITManager.shared.presentJITPrompt(presentingVC: self)
            }
        }
    }

    func updateKnownSources() {
        AppManager.shared.updateKnownSources { result in
            switch result {
            case .failure(let error): debugLog("[SideStore] Failed to update known sources: \(error)")
            case .success((_, let blockedSources)):
                DatabaseManager.shared.persistentContainer.performBackgroundTask { context in
                    let blockedSourceIDs = Set(blockedSources.lazy.map { $0.identifier })
                    let blockedSourceURLs = Set(blockedSources.lazy.compactMap { $0.sourceURL })
                    let predicate = NSPredicate(format: "%K IN %@ OR %K IN %@", #keyPath(Source.identifier), blockedSourceIDs, #keyPath(Source.sourceURL), blockedSourceURLs)
                    let sourceErrors = Source.all(satisfying: predicate, in: context).map { source in
                        let blocked = blockedSources.first { $0.identifier == source.identifier }
                        return SourceError.blocked(source, bundleIDs: blocked?.bundleIDs, existingSource: source)
                    }
                    guard !sourceErrors.isEmpty else { return }
                    Task {
                        for error in sourceErrors {
                            let title = String(format: NSLocalizedString("“%@” Blocked", comment: ""), error.$source.name)
                            let message = [error.localizedDescription, error.recoverySuggestion].compactMap { $0 }.joined(separator: "\n\n")
                            await self.presentAlert(title: title, message: message)
                        }
                    }
                }
            }
        }
    }
}
