import SwiftUI

struct AutomaticRefreshView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                #if os(tvOS)
                Text("Shortcuts automation is not available on Apple TV. Refresh your apps manually from My Apps.")
                #else
                Text("SideStore does not schedule refreshes on its own. Use a personal automation to connect LocalDevVPN and refresh your apps.")

                VStack(alignment: .leading, spacing: 12) {
                    Text("Set up the automation")
                        .font(.headline)
                    Text("In Shortcuts, open Automation and create a personal automation. Choose Time of Day for a nightly run, or Charger and Is Connected. Select Run Immediately.")
                    Text("Add these actions in order:")
                        .font(.headline)
                    Text("1. Enable VPN (LocalDevVPN)")
                    Text("2. Wait 5 seconds")
                    Text("3. Refresh All Apps (SideStore)")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))

                Text("Requires iOS 17 or later and LocalDevVPN 1.4.0 or later. Set up LocalDevVPN before running the automation. After you verify it works, you can turn off Notify When Run.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Link("Open Shortcuts", destination: URL(string: "shortcuts://")!)
                    .buttonStyle(.borderedProminent)
                #endif
            }
            .foregroundStyle(.white)
            .frame(maxWidth: 560, alignment: .leading)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .settingsBackground).ignoresSafeArea())
        .navigationTitle("Automatic Refresh")
    }
}
