import Foundation

// UNSET until you fill them in. Must match server APP_KEY and your hosted server URL.
enum Config {
    static let serverURL = "CHANGE-ME"   // e.g. "https://warn.yourdomain.com"
    static let appKey = "CHANGE-ME"      // same value as APP_KEY on the server

    static var isConfigured: Bool {
        !serverURL.contains("CHANGE-ME") && !appKey.contains("CHANGE-ME") && URL(string: serverURL) != nil
    }
}
