import SwiftUI

struct SignInView: View {
  @EnvironmentObject private var session: OndaSession
  @Environment(\.dismiss) private var dismiss

  @State private var busy = false
  @State private var errorMessage: String?

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          VStack(alignment: .leading, spacing: 6) {
            Text("onda∿")
              .font(.system(size: 38, weight: .regular, design: .serif))
              .foregroundStyle(OndaTheme.ink)
            Text("Lists of the movies, shows, books, albums and games you love.")
              .font(.subheadline)
              .foregroundStyle(OndaTheme.muted)
          }
          .padding(.top, 12)

          VStack(spacing: 12) {
            Button {
              runProviderSignIn { try await AppleSignIn.token() }
            } label: {
              Label("Continue with Apple", systemImage: "apple.logo")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(OndaTheme.ink)
            .foregroundStyle(OndaTheme.paper)
            .disabled(busy)

            if GoogleAccount.isConfigured {
              Button {
                runProviderSignIn { try await GoogleAccount.token() }
              } label: {
                Text("Continue with Google")
                  .frame(maxWidth: .infinity)
                  .padding(.vertical, 12)
              }
              .buttonStyle(.bordered)
              .tint(OndaTheme.ink)
              .disabled(busy)
            }

            if session.guestEnabled {
              Button {
                runGuestSignIn()
              } label: {
                Text("Continue as Guest (dev)")
                  .frame(maxWidth: .infinity)
                  .padding(.vertical, 10)
              }
              .buttonStyle(.bordered)
              .tint(OndaTheme.muted)
              .disabled(busy)
            }
          }

          if let errorMessage {
            Text(errorMessage)
              .font(.footnote)
              .foregroundStyle(OndaTheme.danger)
          }

          #if DEBUG
            if !OndaSession.stagingServer.isEmpty {
              Divider()
              VStack(alignment: .leading, spacing: 8) {
                Text("Backend (Debug)")
                  .font(.caption.weight(.semibold))
                  .foregroundStyle(OndaTheme.muted)
                Picker(
                  "Backend",
                  selection: Binding(
                    get: { session.serverURL },
                    set: { session.switchServer(to: $0) }
                  )
                ) {
                  Text("This worktree").tag(OndaSession.builtInServer)
                  Text("Staging").tag(OndaSession.stagingServer)
                }
                .pickerStyle(.segmented)
                Text(session.serverURL)
                  .font(.caption2.monospaced())
                  .foregroundStyle(OndaTheme.muted)
              }
            }
          #endif
        }
        .padding(20)
      }
      .background(OndaTheme.paper)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close") { dismiss() }
        }
      }
    }
  }

  private func runProviderSignIn(_ fetch: @escaping () async throws -> ProviderToken) {
    busy = true
    errorMessage = nil
    Task {
      defer { busy = false }
      do {
        let token = try await fetch()
        try await session.signIn(.provider(token))
        dismiss()
      } catch ProviderSignInError.cancelled {
        // User cancelled the native sheet.
      } catch {
        errorMessage = error.localizedDescription
      }
    }
  }

  private func runGuestSignIn() {
    busy = true
    errorMessage = nil
    Task {
      defer { busy = false }
      do {
        try await session.signIn(.guest)
        dismiss()
      } catch {
        errorMessage = error.localizedDescription
      }
    }
  }
}
