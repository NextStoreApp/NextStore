//
//  ExperimentalFeaturesView.swift
//  SideStore
//
//  Created by Magesh K on 8/2/26.
//  Copyright © 2026 SideStore. All rights reserved.
//

import SwiftUI

struct ExperimentalFeaturesView: View {
    @State private var isMinimuxerBackendHotswapEnabled: Bool = UserDefaults.standard.isMinimuxerBackendHotswapEnabled

    var body: some View {
        SettingsForm {
            Section("STANDALONE FEATURES") {
                if #available(iOS 26.0, *) {
                    NavigationLink("Wireless Pairing", destination: WirelessPairView())
                }
                NavigationLink("Cache Management", destination: CacheManagementView())
            }

            Section("MINIMUXER") {
                Toggle("Enable Minimuxer Backend Hotswap", isOn: Binding(
                    get: { isMinimuxerBackendHotswapEnabled },
                    set: { newValue in
                        isMinimuxerBackendHotswapEnabled = newValue
                        UserDefaults.standard.isMinimuxerBackendHotswapEnabled = newValue
                    }
                ))
                .tint(.green)
            }
        }
        .navigationTitle("Experimental Features")
        #if !os(tvOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
    }
}
