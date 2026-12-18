import Foundation
import SwiftUI

struct ActiveWarning: Decodable, Equatable {
    let id: String
    let level: Int
    let message: String
    let phrase: String
    let acked: Bool
}

@MainActor
final class WarningModel: ObservableObject {
    static let shared = WarningModel()

    @Published var active: ActiveWarning?
    @Published var status = "Starting..."
    @Published var notificationsDenied = false
    private(set) var deviceToken: String?

    private func request(_ path: String, method: String = "GET", body: [String: String]? = nil) -> URLRequest? {
        guard Config.isConfigured, let url = URL(string: Config.serverURL + path) else { return nil }
        var r = URLRequest(url: url, timeoutInterval: 15)
        r.httpMethod = method
        r.setValue(Config.appKey, forHTTPHeaderField: "x-app-key")
        if let body {
            r.setValue("application/json", forHTTPHeaderField: "content-type")
            r.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        return r
    }

    func register(token: String) async {
        deviceToken = token
        guard let r = request("/api/register", method: "POST", body: ["token": token]) else {
            status = "Server not configured in Config.swift"
            return
        }
        do {
            let (_, resp) = try await URLSession.shared.data(for: r)
            status = (resp as? HTTPURLResponse)?.statusCode == 200 ? "Connected. Warnings are on." : "Server rejected registration"
        } catch {
            status = "Cannot reach server"
        }
    }

    func refresh() async {
        guard let r = request("/api/active") else { return }
        struct Reply: Decodable { let active: ActiveWarning? }
        guard let (data, resp) = try? await URLSession.shared.data(for: r),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let reply = try? JSONDecoder().decode(Reply.self, from: data) else { return }
        active = (reply.active?.acked == false) ? reply.active : nil
    }

    func acknowledge(how: String) async {
        guard let w = active, let r = request("/api/ack", method: "POST", body: ["id": w.id, "how": how]) else { return }
        if let (_, resp) = try? await URLSession.shared.data(for: r),
           (resp as? HTTPURLResponse)?.statusCode == 200 {
            active = nil
        }
    }

    /// Pure check, used by the blocking screen.
    nonisolated static func unlockMethod(input: String, phrase: String) -> String? {
        func norm(_ s: String) -> String {
            s.lowercased().split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        }
        if input.trimmingCharacters(in: .whitespacesAndNewlines) == "123" { return "code" }
        if !phrase.isEmpty && norm(input) == norm(phrase) { return "phrase" }
        return nil
    }
}
