import Foundation
import UIKit
import UserNotifications

final class NotificationPermissionService: PermissionService {
    
    func askUser() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            return granted
        } catch {
            print("\(FlatMasterParams.logTag) Permission error: \(error)")
            return false
        }
    }
    
    func enablePush() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
}
