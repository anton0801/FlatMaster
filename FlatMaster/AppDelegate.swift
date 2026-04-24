import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private let bootstrapManager = BootstrapManager()
    private let attributionRouter = AttributionRouter()
    private let pushRouter = PushRouter()
    private let trackingCoordinator = TrackingCoordinator()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        // Wire up callbacks
        attributionRouter.onAttributionReady = { [weak self] data in
            self?.broadcastAttribution(data)
        }
        
        attributionRouter.onDeeplinksReady = { [weak self] data in
            self?.broadcastDeeplinks(data)
        }
        
        // Bootstrap Firebase + Messaging
        bootstrapManager.configureFirebase()
        bootstrapManager.configureMessaging(messagingDelegate: self, notificationDelegate: self)
        
        // Configure AppsFlyer SDK
        trackingCoordinator.configure(router: attributionRouter)
        
        // Handle launch from push
        if let msgData = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            pushRouter.handle(msgData)
        }
        
        // Observe lifecycle
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
       
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    @objc private func onActivation() {
        trackingCoordinator.startTracking()
    }
    
    private func broadcastAttribution(_ data: [AnyHashable: Any]) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            NotificationCenter.default.post(
                name: .init("ConversionDataReceived"),
                object: nil,
                userInfo: ["conversionData": data]
            )
        }
    }
    
    private func broadcastDeeplinks(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("deeplink_values"),
            object: nil,
            userInfo: ["deeplinksData": data]
        )
    }
}

// MARK: - Messaging Delegate

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        messaging.token { token, err in
            guard err == nil, let t = token else { return }
            
            UserDefaults.standard.set(t, forKey: StorageKey.fcmToken.rawValue)
            UserDefaults.standard.set(t, forKey: StorageKey.pushToken.rawValue)
            UserDefaults(suiteName: FlatMasterParams.suiteName)?.set(t, forKey: "shared_fcm")
        }
    }
}

// MARK: - Notification Delegate

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        pushRouter.handle(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        pushRouter.handle(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        pushRouter.handle(userInfo)
        completionHandler(.newData)
    }
}

// MARK: - Bootstrap Manager

final class BootstrapManager: NSObject {
    
    func configureFirebase() {
        FirebaseApp.configure()
    }
    
    func configureMessaging(
        messagingDelegate: MessagingDelegate,
        notificationDelegate: UNUserNotificationCenterDelegate
    ) {
        Messaging.messaging().delegate = messagingDelegate
        UNUserNotificationCenter.current().delegate = notificationDelegate
        UIApplication.shared.registerForRemoteNotifications()
    }
}

// MARK: - Attribution Router (буферизация + объединение)

final class AttributionRouter: NSObject {
    
    var onAttributionReady: (([AnyHashable: Any]) -> Void)?
    var onDeeplinksReady: (([AnyHashable: Any]) -> Void)?
    
    private var attributionBuffer: [AnyHashable: Any] = [:]
    private var deeplinksBuffer: [AnyHashable: Any] = [:]
    private var mergeTimer: Timer?
    
    func acceptAttribution(_ data: [AnyHashable: Any]) {
        attributionBuffer = data
        armMergeTimer()
        
        if !deeplinksBuffer.isEmpty {
            performMerge()
        }
    }
    
    func acceptDeeplinks(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: StorageKey.bootFlag.rawValue) else { return }
        
        deeplinksBuffer = data
        onDeeplinksReady?(data)
        mergeTimer?.invalidate()
        
        if !attributionBuffer.isEmpty {
            performMerge()
        }
    }
    
    private func armMergeTimer() {
        mergeTimer?.invalidate()
        mergeTimer = Timer.scheduledTimer(
            withTimeInterval: 2.5,
            repeats: false
        ) { [weak self] _ in
            self?.performMerge()
        }
    }
    
    private func performMerge() {
        var combined = attributionBuffer
        
        for (key, value) in deeplinksBuffer {
            let prefixed = "deep_\(key)"
            if combined[prefixed] == nil {
                combined[prefixed] = value
            }
        }
        
        onAttributionReady?(combined)
    }
}

// MARK: - Push Router (извлечение URL из payload)

final class PushRouter: NSObject {
    
    func handle(_ payload: [AnyHashable: Any]) {
        guard let url = extractURL(from: payload) else { return }
        
        UserDefaults.standard.set(url, forKey: StorageKey.temporaryURL.rawValue)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            NotificationCenter.default.post(
                name: .init("LoadTempURL"),
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func extractURL(from payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String {
            return direct
        }
        
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String {
            return url
        }
        
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String {
            return url
        }
        
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String {
            return url
        }
        
        return nil
    }
}

// MARK: - Tracking Coordinator (AppsFlyer SDK)

final class TrackingCoordinator: NSObject, AppsFlyerLibDelegate, DeepLinkDelegate {
    
    private weak var router: AttributionRouter?
    
    func configure(router: AttributionRouter) {
        self.router = router
        
        let sdk = AppsFlyerLib.shared()
        sdk.appsFlyerDevKey = FlatMasterParams.distributionKey
        sdk.appleAppID = FlatMasterParams.identifier
        sdk.delegate = self
        sdk.deepLinkDelegate = self
        sdk.isDebug = false
    }
    
    func startTracking() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
    
    // MARK: - AppsFlyer Delegate
    
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        router?.acceptAttribution(data)
    }
    
    func onConversionDataFail(_ error: Error) {
        let errorData: [AnyHashable: Any] = [
            "error": true,
            "error_desc": error.localizedDescription
        ]
        router?.acceptAttribution(errorData)
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status,
              let link = result.deepLink else { return }
        
        router?.acceptDeeplinks(link.clickEvent)
    }
}
