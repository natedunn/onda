import ConvexMobile
import SwiftUI

struct RootView: View {
  @EnvironmentObject private var session: OndaSession
  @State private var showingSignIn = false

  var body: some View {
    TabView {
      Tab("Explore", systemImage: "safari") {
        ExploreTabView()
      }
      Tab("Lists", systemImage: "list.bullet.rectangle") {
        ListsTabView(showingSignIn: $showingSignIn)
      }
      Tab("Releases", systemImage: "calendar") {
        ReleasesTabView()
      }
      Tab("Profile", systemImage: "person") {
        ProfileTabView(showingSignIn: $showingSignIn)
      }
    }
    .tint(OndaTheme.ink)
    .sheet(isPresented: $showingSignIn) {
      SignInView()
        .environmentObject(session)
    }
  }
}

private struct ExploreTabView: View {
  @EnvironmentObject private var session: OndaSession
  @State private var recent: [OndaRecentList] = []

  var body: some View {
    NavigationStack {
      List {
        if recent.isEmpty {
          Text("Recent public lists will appear here once connected to a seeded backend.")
            .font(.subheadline)
            .foregroundStyle(OndaTheme.muted)
        } else {
          Section("Recent Public Lists") {
            ForEach(recent) { list in
              VStack(alignment: .leading, spacing: 4) {
                Text("\(list.emoji.map { "\($0) " } ?? "")\(list.name)")
                  .font(.headline)
                  .foregroundStyle(OndaTheme.ink)
                Text("@\(list.owner.username) · \(Int(list.itemCount)) items")
                  .font(.caption)
                  .foregroundStyle(OndaTheme.muted)
              }
              .padding(.vertical, 2)
            }
          }
        }
      }
      .navigationTitle("Explore")
      .task(id: session.serverURL) {
        do {
          for try await rows in session.client.subscribe(to: "lists:recent", yielding: [OndaRecentList].self).values {
            recent = rows
          }
        } catch {}
      }
    }
  }
}

private struct ListsTabView: View {
  @EnvironmentObject private var session: OndaSession
  @Binding var showingSignIn: Bool
  @State private var lists: [OndaMyList] = []
  @State private var creating = false

  var body: some View {
    NavigationStack {
      Group {
        if session.authState == .signedIn {
          List {
            if lists.isEmpty {
              Text("No lists yet. Tap + to create your first list.")
                .font(.subheadline)
                .foregroundStyle(OndaTheme.muted)
            } else {
              ForEach(lists) { list in
                Text("\(list.emoji.map { "\($0) " } ?? "")\(list.name)")
                  .foregroundStyle(OndaTheme.ink)
              }
            }
          }
          .toolbar {
            ToolbarItem(placement: .primaryAction) {
              Button {
                createList()
              } label: {
                Image(systemName: "plus")
              }
              .disabled(creating)
            }
          }
          .task(id: session.serverURL) {
            do {
              for try await rows in session.client.subscribe(to: "lists:mine", yielding: [OndaMyList].self).values {
                lists = rows
              }
            } catch {}
          }
        } else {
          ContentUnavailableView {
            Label("Your Lists", systemImage: "list.bullet.rectangle")
          } description: {
            Text("Sign in to create and edit your lists.")
          } actions: {
            Button("Sign in") { showingSignIn = true }
              .buttonStyle(.borderedProminent)
          }
        }
      }
      .navigationTitle("Lists")
    }
  }

  private func createList() {
    creating = true
    Task {
      defer { creating = false }
      let _: [String: String]? = try? await session.client.mutation("lists:create")
    }
  }
}

private struct ReleasesTabView: View {
  var body: some View {
    NavigationStack {
      ContentUnavailableView(
        "Release Calendar",
        systemImage: "calendar",
        description: Text("Upcoming movies, shows, books, albums, and games.")
      )
      .navigationTitle("Releases")
    }
  }
}

private struct ProfileTabView: View {
  @EnvironmentObject private var session: OndaSession
  @Binding var showingSignIn: Bool

  var body: some View {
    NavigationStack {
      List {
        if let user = session.viewer {
          Section {
            VStack(alignment: .leading, spacing: 4) {
              Text(user.name ?? "@\(user.username)")
                .font(.title3.weight(.semibold))
              Text("@\(user.username)")
                .font(.subheadline)
                .foregroundStyle(OndaTheme.muted)
              if let bio = user.bio, !bio.isEmpty {
                Text(bio)
                  .font(.subheadline)
                  .padding(.top, 4)
              }
            }
            .padding(.vertical, 4)
          }

          Section {
            Button("Sign out", role: .destructive) {
              Task { await session.signOut() }
            }
          }
        } else {
          Section {
            Button("Sign in to Onda") { showingSignIn = true }
          }
        }

        if showDebug {
          Section("Developer") {
            NavigationLink("Debug") {
              DebugView()
            }
          }
        }
      }
      .navigationTitle("Profile")
    }
  }

  private var showDebug: Bool {
    #if DEBUG
      true
    #else
      session.isDeveloper
    #endif
  }
}
