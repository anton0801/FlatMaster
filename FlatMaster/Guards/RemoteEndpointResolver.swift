import AppsFlyerLib
import FirebaseCore
import WebKit
import FirebaseMessaging

final class RemoteEndpointResolver: EndpointService {
    
    private let session: URLSession
    private let retryDelays: [Double] = [42.0, 84.0, 168.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    private var webViewUserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""
    
    func resolveResource(context: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: FlatMasterParams.backend) else {
            throw FlatMasterError.malformedResponse
        }
        
        var payload: [String: Any] = context
        payload["os"] = "iOS"
        payload["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        payload["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        payload["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        payload["store_id"] = "id\(FlatMasterParams.identifier)"
        payload["push_token"] = UserDefaults.standard.string(forKey: StorageKey.pushToken.rawValue)
            ?? Messaging.messaging().fcmToken
        payload["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(webViewUserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        var lastError: Error?
        
        for (attempt, delay) in retryDelays.enumerated() {
            do {
                let result = try await performAttempt(request: request, delay: delay, attempt: attempt)
                return result
            } catch FlatMasterError.serverRejected {
                throw FlatMasterError.serverRejected
            } catch FlatMasterError.rateLimited {
                let backoff = delay * Double(attempt + 1)
                try await Task.sleep(nanoseconds: UInt64(backoff * 1_000_000_000))
                continue
            } catch {
                lastError = error
                if attempt < retryDelays.count - 1 {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            }
        }
        
        throw lastError ?? FlatMasterError.networkDown
    }
    
    private func performAttempt(request: URLRequest, delay: Double, attempt: Int) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw FlatMasterError.networkDown
        }
        
        if http.statusCode == 404 {
            print("\(FlatMasterParams.logTag) 404 → server rejected")
            throw FlatMasterError.serverRejected
        }
        
        if http.statusCode == 429 {
            throw FlatMasterError.rateLimited
        }
        
        guard (200...299).contains(http.statusCode) else {
            throw FlatMasterError.networkDown
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw FlatMasterError.malformedResponse
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw FlatMasterError.malformedResponse
        }
        
        if !ok {
            throw FlatMasterError.serverRejected
        }
        
        guard let url = json["url"] as? String else {
            throw FlatMasterError.malformedResponse
        }
        
        return url
    }
}
