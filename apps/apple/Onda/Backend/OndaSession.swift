import Combine
import ConvexMobile
import Foundation

/// App-wide connection to Onda's Convex backend, session state, and live
/// viewer/requirements subscriptions.
@MainActor
final class OndaSession: ObservableObject {
  enum AuthState: Equatable {
    case starting
    case signedOut
    case signedIn
  }

  @Published private(set) var authState: AuthState = .starting
  @Published private(set) var serverURL: String
  @Published private(set) var viewer: OndaUser?
  @Published private(set) var guestEnabled = false
  @Published private(set) var isDeveloper = false
  @Published private(set) var minimumBuild: String?
  @Published private(set) var needsUpdate = false

  private(set) var client: ConvexClientWithAuth<AuthTokens>
  private(set) var auth: OndaAuth

  private var authCancellable: AnyCancellable?
  private var subscriptions: [Task<Void, Never>] = []

  /// Built-in backend URL from Info.plist (production in Release; local or
  /// branch preview in Debug).
  static let builtInServer =
    Bundle.main.object(forInfoDictionaryKey: "OndaConvexURL") as? String ?? ""

  /// Optional staging backend URL (Debug builds only).
  static let stagingServer =
    Bundle.main.object(forInfoDictionaryKey: "OndaStagingURL") as? String ?? ""

  static var currentBuild: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
  }

  static var currentVersion: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
  }

  init() {
    #if DEBUG
      let saved = UserDefaults.standard.string(forKey: "server")
      let url =
        saved.flatMap { saved in
          saved == Self.stagingServer && !saved.isEmpty ? saved : nil
        } ?? Self.builtInServer
    #else
      let url = Self.builtInServer
    #endif
    serverURL = url
    let (client, auth) = Self.makeClient(url)
    self.client = client
    self.auth = auth
  }

  func start() {
    authCancellable?.cancel()
    authCancellable = client.authState
      .receive(on: DispatchQueue.main)
      .sink { [weak self] state in
        guard let self else { return }
        switch state {
        case .loading:
          if self.authState == .starting { break }
        case .authenticated:
          self.authState = .signedIn
          self.subscribeAuthenticated()
        case .unauthenticated:
          self.authState = .signedOut
          self.viewer = nil
          self.isDeveloper = false
        }
      }

    subscribePublic()

    Task {
      let result = await client.loginFromCache()
      if case .failure = result {
        self.authState = .signedOut
      }
    }
  }

  func switchServer(to url: String) {
    #if DEBUG
      let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmed.isEmpty, trimmed != serverURL else { return }
      cancelSubscriptions()
      UserDefaults.standard.set(trimmed, forKey: "server")
      serverURL = trimmed
      let (client, auth) = Self.makeClient(trimmed)
      self.client = client
      self.auth = auth
      self.viewer = nil
      self.isDeveloper = false
      self.authState = .starting
      start()
    #endif
  }

  func signIn(_ method: SignInMethod) async throws {
    auth.prepare(method)
    let result = await client.login()
    if case .failure(let error) = result {
      throw error
    }
  }

  func signOut() async {
    await client.logout()
    viewer = nil
    isDeveloper = false
    authState = .signedOut
  }

  private func subscribePublic() {
    cancelSubscriptions()

    subscriptions.append(
      Task {
        do {
          for try await req in client.subscribe(to: "app:requirements", yielding: AppRequirements.self).values {
            self.minimumBuild = req.minimumOndaIosBuild
            if let min = req.minimumOndaIosBuild {
              self.needsUpdate = BuildVersion.isOlder(Self.currentBuild, than: min)
            } else {
              self.needsUpdate = false
            }
          }
        } catch {}
      }
    )

    subscriptions.append(
      Task {
        do {
          for try await enabled in client.subscribe(to: "users:guestEnabled", yielding: Bool.self).values {
            self.guestEnabled = enabled
          }
        } catch {}
      }
    )
  }

  private func subscribeAuthenticated() {
    subscriptions.append(
      Task {
        do {
          for try await user in client.subscribe(to: "users:viewer", yielding: OndaUser?.self).values {
            self.viewer = user
          }
        } catch {}
      }
    )

    subscriptions.append(
      Task {
        do {
          for try await dev in client.subscribe(to: "app:developer", yielding: Bool.self).values {
            self.isDeveloper = dev
          }
        } catch {}
      }
    )
  }

  private func cancelSubscriptions() {
    for task in subscriptions { task.cancel() }
    subscriptions.removeAll()
  }

  private static func makeClient(_ url: String) -> (ConvexClientWithAuth<AuthTokens>, OndaAuth) {
    let auth = OndaAuth(deploymentUrl: url)
    let client = ConvexClientWithAuth(deploymentUrl: url, authProvider: auth)
    return (client, auth)
  }
}
