import AuthenticationServices
import Combine
import CryptoKit
import Foundation

class OneDriveService: NSObject, CloudStorageService, ObservableObject,
    ASWebAuthenticationPresentationContextProviding
{

    @Published var isAuthenticated = false
    private let tokenEndpoint = "https://login.microsoftonline.com/common/oauth2/v2.0/token"
    private let uploadEndpoint = "https://graph.microsoft.com/v1.0/me/drive/root:/"

    private var clientID: String = ""
    private var accessToken: String?

    // PKCE
    private var codeVerifier: String?

    func configure(clientID: String) {
        self.clientID = clientID
    }

    // MARK: - CloudStorageService

    func upload(data: Data, filename: String, progressHandler: @escaping (Double) -> Void)
        async throws -> URL
    {
        guard let token = accessToken else {
            throw NSError(
                domain: "OneDriveService", code: 401,
                userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])
        }

        // Simple upload for small files (< 4MB)
        // PUT /me/drive/root:/{filename}:/content
        let urlString = "https://graph.microsoft.com/v1.0/me/drive/root:/\(filename):/content"
        guard let url = URL(string: urlString) else {
            throw NSError(
                domain: "OneDriveService", code: 400,
                userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")

        // Upload
        let (responseData, response) = try await URLSession.shared.upload(for: request, from: data)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(
                domain: "OneDriveService", code: 500,
                userInfo: [NSLocalizedDescriptionKey: "Upload failed"])
        }

        if httpResponse.statusCode == 401 {
            // Token expired or invalid
            DispatchQueue.main.async {
                self.accessToken = nil
                self.isAuthenticated = false
                UserDefaults.standard.removeObject(forKey: "onedrive_accesstoken")
            }
            throw NSError(
                domain: "OneDriveService", code: 401,
                userInfo: [NSLocalizedDescriptionKey: "Not authenticated (Token Expired)"])
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw NSError(
                domain: "OneDriveService", code: 500,
                userInfo: [NSLocalizedDescriptionKey: "Upload failed: \(httpResponse.statusCode)"])
        }

        // Parse response to get webUrl
        if let json = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any],
            let webUrl = json["webUrl"] as? String,
            let finalURL = URL(string: webUrl)
        {
            return finalURL
        }

        // Fallback
        return URL(string: "https://onedrive.live.com")!
    }

    func download(url: URL) async throws -> Data {
        // Not implemented for this PoC
        return Data()
    }

    // MARK: - Authentication (PKCE)

    func login() async throws {
        guard !clientID.isEmpty else { return }

        // 1. Generate Code Verifier and Challenge
        let verifier = generateCodeVerifier()
        self.codeVerifier = verifier
        let challenge = generateCodeChallenge(from: verifier)

        // 2. Authorize URL
        var components = URLComponents(
            string: "https://login.microsoftonline.com/common/oauth2/v2.0/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(
                name: "redirect_uri", value: "msauth.\(Bundle.main.bundleIdentifier!)://auth"),
            URLQueryItem(name: "response_mode", value: "query"),
            URLQueryItem(
                name: "scope", value: "Files.ReadWrite.All offline_access options.ReadWrite"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]

        guard let authURL = components.url else { return }

        // 3. ASWebAuthenticationSession
        return try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL, callbackURLScheme: "msauth.\(Bundle.main.bundleIdentifier!)"
            ) { callbackURL, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let callbackURL = callbackURL,
                    let queryItems = URLComponents(string: callbackURL.absoluteString)?.queryItems,
                    let code = queryItems.first(where: { $0.name == "code" })?.value
                else {
                    continuation.resume(
                        throwing: NSError(
                            domain: "OneDriveService", code: 0,
                            userInfo: [NSLocalizedDescriptionKey: "No code found"]))
                    return
                }

                // 4. Exchange code for token
                Task {
                    do {
                        try await self.exchangeCodeForToken(code: code)
                        continuation.resume()
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
            session.presentationContextProvider = self
            session.start()
        }
    }

    private func exchangeCodeForToken(code: String) async throws {
        guard let verifier = codeVerifier else { return }

        var request = URLRequest(url: URL(string: tokenEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let bodyParams = [
            "client_id": clientID,
            "scope": "Files.ReadWrite.All offline_access options.ReadWrite",
            "code": code,
            "redirect_uri": "msauth.\(Bundle.main.bundleIdentifier!)://auth",
            "grant_type": "authorization_code",
            "code_verifier": verifier,
        ]

        request.httpBody = bodyParams.map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let token = json["access_token"] as? String
        {
            DispatchQueue.main.async {
                self.saveToken(token)
            }
        } else {
            throw NSError(
                domain: "OneDriveService", code: 500,
                userInfo: [NSLocalizedDescriptionKey: "Failed to parse token"])
        }
    }

    // MARK: - PKCE Helpers

    private func generateCodeVerifier() -> String {
        var buffer = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, buffer.count, &buffer)
        return Data(buffer).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        guard let data = verifier.data(using: .ascii) else { return "" }
        let digest = SHA256.hash(data: data)
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Persistence

    private func saveToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: "onedrive_accesstoken")
        self.accessToken = token
        self.isAuthenticated = true
    }

    private func loadToken() {
        if let token = UserDefaults.standard.string(forKey: "onedrive_accesstoken") {
            self.accessToken = token
            self.isAuthenticated = true
        }
    }

    override init() {
        super.init()
        loadToken()
    }

    // MARK: - ASWebAuthenticationPresentationContextProviding
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // Correctly find the key window for authentication
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
