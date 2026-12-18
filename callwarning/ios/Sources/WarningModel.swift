import Foundation
import SwiftUI
import UserNotifications

struct ActiveWarning: Equatable {
    let id: String
    let level: Int
    let message: String
    let phrase: String

    /// Reads the custom fields the Android panel puts next to "aps".
    static func from(userInfo: [AnyHashable: Any], body: String) -> ActiveWarning? {
        guard let id = userInfo["id"] as? String, !id.isEmpty,
              let level = userInfo["level"] as? Int, (1...3).contains(level) else { return nil }
        return ActiveWarning(id: id, level: level, message: body, phrase: (userInfo["phrase"] as? String) ?? "")
    }
}

@MainActor
final class WarningModel: ObservableObject {
    static let shared = WarningModel()
    private let ackedKey = "ackedWarningIDs"

    @Published var active: ActiveWarning?
    @Published var status = "Starting..."
    @Published var notificationsDenied = false
    @Published var deviceToken: String?

    /// Looks at warnings still sitting in the notification center and shows the newest unconfirmed one.
    func refresh() async {
        let acked = Set(UserDefaults.standard.stringArray(forKey: ackedKey) ?? [])
        let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
        active = delivered
            .sorted { $0.date > $1.date }
            .compactMap { ActiveWarning.from(userInfo: $0.request.content.userInfo, body: $0.request.content.body) }
            .first { !acked.contains($0.id) }
    }

    func acknowledge() {
        guard let w = active else { return }
        var acked = UserDefaults.standard.stringArray(forKey: ackedKey) ?? []
        acked.append(w.id)
        UserDefaults.standard.set(Array(acked.suffix(50)), forKey: ackedKey)
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        active = nil
    }

    /// Pure check, used by the blocking screen. Returns how it was unlocked, or nil.
    nonisolated static func unlockMethod(input: String, phrase: String) -> String? {
        func norm(_ s: String) -> String {
            s.lowercased().split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        }
        if input.trimmingCharacters(in: .whitespacesAndNewlines) == "123" { return "code" }
        if !phrase.isEmpty && norm(input) == norm(phrase) { return "phrase" }
        return nil
    }
}
