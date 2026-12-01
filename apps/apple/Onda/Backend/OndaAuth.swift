import ConvexMobile
import Foundation

/// A signed-in session returned by @convex-dev/auth v2.
struct AuthTokens: Codable, Sendable {
  let accessToken: String
  let refreshToken: String
  let refreshTokenExpiresAt: Double
  let userId: String
}

enum SignInMethod: Sendable {
  /// Native Apple or Google ID token (`nativeSignIn:signInWithIdToken`).
  case provider(ProviderToken)
  /// Dev-only guest account (`auth:signInAsGuest`, requires AUTH_DEV_GUEST=true).
  case guest
}

enum AuthFailure: LocalizedError {
  case noSession
  case refused(String)

  var errorDescription: String? {
    switch self {
    case .noSession: "Signed out"
    case .refused(let why): why
    }
  }
}

/// Bridges ConvexMobile's AuthProvider with Onda's @convex-dev/auth backend.
/// Keeps one refresh token per deployment URL in the Keychain.
final class OndaAuth: AuthProvider, @unchecked Sendable {
  typealias T = AuthTokens

  private let anonymous: ConvexClient
  private let keychain: Keychain
  private let lock = NSLock()
  private var method: SignInMethod = .guest

  init(deploymentUrl: String) {
    anonymous = ConvexClient(deploymentUrl: deploymentUrl)
    keychain = Keychain(account: "session:\(deploymentUrl)")
  }

  var savedUserId: String? {
    let saved: AuthTokens? = keychain.load()
    return saved?.userId
  }

  func prepare(_ method: SignInMethod) {
    lock.withLock { self.method = method }
  }

  func login(onIdToken: @Sendable @escaping (String?) -> Void) async throws -> AuthTokens {
    let tokens: AuthTokens
    switch lock.withLock({ method }) {
    case .provider(let token):
      var args: [String: ConvexEncodable?] = [
        "provider": token.provider.rawValue,
        "idToken": token.idToken,
        "nonce": token.nonce,
      ]
      if let name = token.name { args["name"] = name }
      do {
        let result: SignInResult = try await anonymous.action(
          "nativeSignIn:signInWithIdToken", with: args)
        tokens = try result.completed()
      } catch let error as ClientError {
        throw AuthFailure.refused(ProviderRefusal.describe(error, token.provider))
      }
    case .guest:
      let result: SignInResult = try await anonymous.mutation("auth:signInAsGuest")
      tokens = try result.completed()
    }
    try keychain.save(tokens)
    return tokens
  }

  func loginFromCache(onIdToken: @Sendable @escaping (String?) -> Void) async throws -> AuthTokens {
    guard let saved: AuthTokens = keychain.load() else { throw AuthFailure.noSession }
    let result: RefreshResult = try await anonymous.mutation(
      "auth:refreshSession", with: ["refreshToken": saved.refreshToken])
    guard result.kind == "rotated", let tokens = result.tokens else {
      keychain.delete()
      throw AuthFailure.noSession
    }
    try keychain.save(tokens)
    return tokens
  }

  func logout() async throws {
    if let saved: AuthTokens = keychain.load() {
      try? await anonymous.mutation("auth:signOut", with: ["refreshToken": saved.refreshToken])
    }
    keychain.delete()
  }

  func extractIdToken(from authResult: AuthTokens) -> String {
    authResult.accessToken
  }
}

private struct SignInResult: Decodable {
  struct UserError: Decodable {
    let error: String
  }

  let status: String
  let tokens: AuthTokens?
  let userError: UserError?

  func completed() throws -> AuthTokens {
    if status == "complete", let tokens { return tokens }
    throw AuthFailure.refused(userError?.error ?? "This server didn't allow that sign-in.")
  }
}

private struct RefreshResult: Decodable {
  let kind: String
  let tokens: AuthTokens?
}

enum ProviderRefusal {
  static func describe(_ error: ClientError, _ provider: ProviderToken.Provider) -> String {
    guard case .ConvexError(let data) = error else {
      return "Couldn't reach Onda. Check your connection and try again."
    }
    let code = (try? JSONDecoder().decode(String.self, from: Data(data.utf8))) ?? data
    switch code {
    case "NOT_CONFIGURED":
      return "This server doesn't offer \(provider.label) sign-in yet."
    case "WRONG_AUDIENCE":
      return "This server doesn't accept sign-ins from this build of Onda."
    case "EXPIRED", "NONCE_USED", "WRONG_NONCE", "INVALID_TOKEN":
      return "\(provider.label) sign-in didn't go through. Try again."
    default:
      return "\(provider.label) sign-in didn't go through. Try again."
    }
  }
}
