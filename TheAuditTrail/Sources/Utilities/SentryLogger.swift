import Foundation

/// Placeholder for Sentry integration.
/// Replace with actual Sentry SDK calls when configured.
enum SentryLogger {
    static func capture(error: Error, context: [String: Any] = [:]) {
        // TODO: Replace with SentrySDK.capture(error:) when Sentry is integrated
        print("[Sentry Placeholder] Error: \(error.localizedDescription), context: \(context)")
    }

    static func breadcrumb(_ message: String, category: String = "app") {
        // TODO: Replace with SentrySDK.addBreadcrumb() when Sentry is integrated
        print("[Sentry Placeholder] Breadcrumb [\(category)]: \(message)")
    }

    static func setUser(id: String, email: String?) {
        // TODO: Replace with SentrySDK.setUser() when Sentry is integrated
        print("[Sentry Placeholder] User: \(id), email: \(email ?? "nil")")
    }
}
