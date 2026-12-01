import SwiftUI

struct DebugView: View {
  @EnvironmentObject private var session: OndaSession

  var body: some View {
    List {
      Section("Build") {
        LabeledContent("Version", value: "\(OndaSession.currentVersion) (\(OndaSession.currentBuild))")
        LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "unknown")
        LabeledContent("Minimum Build", value: session.minimumBuild ?? "unset")
      }

      Section("Backend") {
        Text(session.serverURL)
          .font(.caption.monospaced())
          .textSelection(.enabled)
        if let user = session.viewer {
          LabeledContent("User ID", value: user.id)
          LabeledContent("Username", value: "@\(user.username)")
        } else {
          LabeledContent("Account", value: "Signed out")
        }
      }

      #if DEBUG
        if !OndaSession.stagingServer.isEmpty {
          Section("Switch Backend") {
            Button("Use This Worktree") {
              session.switchServer(to: OndaSession.builtInServer)
            }
            Button("Use Staging") {
              session.switchServer(to: OndaSession.stagingServer)
            }
          }
        }
      #endif
    }
    .navigationTitle("Debug")
  }
}
