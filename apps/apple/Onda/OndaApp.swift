import SwiftUI

@main
struct OndaApp: App {
  @StateObject private var session = OndaSession()

  var body: some Scene {
    WindowGroup {
      Group {
        if session.needsUpdate {
          ContentUnavailableView(
            "Update Onda",
            systemImage: "arrow.down.app",
            description: Text("This build is no longer supported. Install the latest build from TestFlight.")
          )
        } else {
          RootView()
            .environmentObject(session)
        }
      }
      .onOpenURL { url in
        _ = GoogleAccount.handle(url)
      }
      .task {
        session.start()
      }
    }
  }
}
