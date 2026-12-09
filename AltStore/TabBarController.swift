//
//  TabBarController.swift
//  AltStore
//
//  Created by Riley Testut on 9/19/19.
//  Copyright © 2019 Riley Testut. All rights reserved.
//

@preconcurrency import UIKit

extension TabBarController
{
    private enum Tab: Int, CaseIterable
    {
        #if os(tvOS)
        case news
        case sources
        case browse
        case myApps
        #else
        case myApps
        case news
        case browse
        #endif
        case settings
    }
}

final class TabBarController: UITabBarController
{
    private var initialSegue: (identifier: String, sender: Any?)?
    
    private var _viewDidAppear = false
    
    #if os(tvOS)
    private var sourcesViewController: SourcesViewController!
    #else
    private var pendingSourcesSender: Any?
    #endif
    
    required init?(coder aDecoder: NSCoder)
    {
        super.init(coder: aDecoder)
        
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.importApp(_:)), name: AppDelegate.importAppDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.presentSources(_:)), name: AppDelegate.addSourceDeepLinkNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.openErrorLog(_:)), name: ToastView.openErrorLogNotification, object: nil)
    }
    
    override func viewDidLoad() 
    {
        super.viewDidLoad()
        debugLog("[TabBarController] viewDidLoad()")
        
        #if os(tvOS)
        let browseNavigationController = self.viewControllers![Tab.browse.rawValue] as! UINavigationController
        browseNavigationController.tabBarItem.image = UIImage(systemName: "bag")
        
        let sourcesNavigationController = self.viewControllers![Tab.sources.rawValue] as! UINavigationController
        self.sourcesViewController = sourcesNavigationController.viewControllers.first as? SourcesViewController
        #else
        for case let navigationController as UINavigationController in self.viewControllers ?? []
        {
            guard let root = navigationController.viewControllers.first else { continue }
            let symbol: String
            switch root
            {
            case is NewsViewController: symbol = "newspaper"
            case is FeaturedViewController: symbol = "bag"
            case is MyAppsViewController: symbol = "square.grid.2x2"
            case is SettingsViewController: symbol = "gearshape"
            default: continue
            }
            guard let image = UIImage(systemName: symbol), let selectedImage = UIImage(systemName: symbol + ".fill") else { continue }
            navigationController.tabBarItem.image = image.withRenderingMode(.alwaysTemplate)
            navigationController.tabBarItem.selectedImage = selectedImage.withRenderingMode(.alwaysTemplate)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(TabBarController.updateAccent), name: ThemeManager.themeDidChangeNotification, object: nil)
        self.updateAccent()
        #if targetEnvironment(simulator)
        self.applyScreenshotRouteIfNeeded()
        #endif
        #endif
    }

    #if !os(tvOS)
    @objc private func updateAccent()
    {
        let accent = UIColor.altPrimary
        let selected = accent.readableAccent(on: .altBackground)
        let badgeForeground = accent.contrastingForeground
        self.tabBar.tintColor = selected

        func apply(to appearance: UITabBarAppearance)
        {
            for layout in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance]
            {
                layout.selected.iconColor = selected
                layout.selected.titleTextAttributes[.foregroundColor] = selected
                for state in [layout.normal, layout.selected, layout.disabled, layout.focused]
                {
                    state.badgeBackgroundColor = accent
                    state.badgeTextAttributes[.foregroundColor] = badgeForeground
                }
            }
        }

        let standard = self.tabBar.standardAppearance
        apply(to: standard)
        self.tabBar.standardAppearance = standard
        if let scrollEdge = self.tabBar.scrollEdgeAppearance
        {
            apply(to: scrollEdge)
            self.tabBar.scrollEdgeAppearance = scrollEdge
        }
    }
    #endif
    
    #if os(iOS) && targetEnvironment(simulator)
    private func applyScreenshotRouteIfNeeded()
    {
        guard let route = UserDefaults.standard.string(forKey: "NextStoreScreenshotRoute") else { return }

        for case let navigationController as UINavigationController in self.viewControllers ?? []
        {
            guard let root = navigationController.viewControllers.first else { continue }

            let matches: Bool
            switch root
            {
            case is MyAppsViewController: matches = route == "myApps"
            case is NewsViewController: matches = route == "news"
            case is FeaturedViewController: matches = route == "browse" || route == "sources"
            case is SettingsViewController: matches = route == "settings" || route.hasPrefix("settings-")
            default: continue
            }

            guard matches else { continue }

            self.selectedViewController = navigationController
            if route == "sources"
            {
                self.presentSources(self)
            }
            else if let settings = root as? SettingsViewController
            {
                DispatchQueue.main.async { settings.openScreenshotPage(route) }
            }
            break
        }
    }
    #endif

    override func viewDidAppear(_ animated: Bool)
    {
        super.viewDidAppear(animated)
        debugLog("[TabBarController] viewDidAppear() — TabBarController is now visible")
        
        _viewDidAppear = true
        
        if let (identifier, sender) = self.initialSegue
        {
            self.initialSegue = nil
            self.performSegue(withIdentifier: identifier, sender: sender)
        }

        #if os(iOS)
        if let sender = self.pendingSourcesSender
        {
            self.pendingSourcesSender = nil
            self.presentSources(sender)
        }
        #endif
    }
    
    override func performSegue(withIdentifier identifier: String, sender: Any?)
    {
        guard _viewDidAppear else {
            self.initialSegue = (identifier, sender)
            return
        }
        
        super.performSegue(withIdentifier: identifier, sender: sender)
    }
}

extension TabBarController
{
    @objc func presentSources(_ sender: Any)
    {
        #if os(iOS)
        guard self._viewDidAppear else {
            self.pendingSourcesSender = sender
            return
        }
        #endif

        if let presentedViewController = self.presentedViewController
        {
            presentedViewController.dismiss(animated: true) {
                self.presentSources(sender)
            }
            
            return
        }

        let sourceURL = (sender as? Notification)?.userInfo?[AppDelegate.addSourceDeepLinkURLKey] as? URL

        #if os(tvOS)
        if let sourceURL
        {
            self.sourcesViewController?.deepLinkSourceURL = sourceURL
        }
        self.selectedIndex = Tab.sources.rawValue
        #else
        guard let navigationController = self.viewControllers?[Tab.browse.rawValue] as? UINavigationController else { return }
        self.selectedViewController = navigationController
        navigationController.viewControllers.first?.navigationItem.searchController?.isActive = false

        if let sourcesViewController = navigationController.viewControllers.first(where: { $0 is SourcesViewController }) as? SourcesViewController
        {
            if navigationController.topViewController !== sourcesViewController
            {
                navigationController.popToViewController(sourcesViewController, animated: true)
            }
            if let sourceURL
            {
                sourcesViewController.deepLinkSourceURL = sourceURL
            }
        }
        else
        {
            let storyboard = UIStoryboard(name: "Sources", bundle: nil)
            let sourcesViewController = storyboard.instantiateViewController(identifier: "sourcesViewController") as! SourcesViewController
            sourcesViewController.deepLinkSourceURL = sourceURL
            navigationController.pushViewController(sourcesViewController, animated: true)
        }
        #endif
    }
}

private extension TabBarController
{
    @objc func importApp(_ notification: Notification)
    {
        self.selectedIndex = Tab.myApps.rawValue
    }

    @objc func openErrorLog(_ notification: Notification)
    {
        self.selectedIndex = Tab.settings.rawValue
    }
}
