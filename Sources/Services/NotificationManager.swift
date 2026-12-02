import Foundation
import UserNotifications

final class NotificationManager: @unchecked Sendable {
    static let shared = NotificationManager()
    private var hasRequestedAuth = false
    
    private init() {}
    
    private var hasValidBundle: Bool {
        Bundle.main.bundleIdentifier != nil
    }
    
    func requestPermissionsIfNeeded() {
        guard hasValidBundle, !hasRequestedAuth else { return }
        hasRequestedAuth = true
        
        DispatchQueue.global(qos: .utility).async {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                if let error = error {
                    AppLogger.shared.log("Запрос разрешения на уведомления: \(error.localizedDescription)", level: "WARN")
                } else {
                    AppLogger.shared.log("Разрешение на системные уведомления получено: \(granted)")
                }
            }
        }
    }
    
    func notifyCompletion(title: String, subtitle: String, body: String) {
        guard hasValidBundle else { return }
        requestPermissionsIfNeeded()
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.subtitle = subtitle
        content.body = body
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // deliver immediately
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                AppLogger.shared.log("Ошибка показа системного уведомления: \(error.localizedDescription)", level: "WARN")
            }
        }
    }
}
