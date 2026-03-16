import Foundation

/// Central configuration loaded from environment or Info.plist.
struct AppConfig {
    let supabaseURL: String
    let supabaseAnonKey: String
    let openAIAPIKey: String
    let anthropicAPIKey: String
    let sentryDSN: String

    static func load() -> AppConfig {
        func env(_ key: String, fallback: String = "") -> String {
            ProcessInfo.processInfo.environment[key] ?? Bundle.main.infoDictionary?[key] as? String ?? fallback
        }

        return AppConfig(
            supabaseURL: env("SUPABASE_URL"),
            supabaseAnonKey: env("SUPABASE_ANON_KEY"),
            openAIAPIKey: env("OPENAI_API_KEY"),
            anthropicAPIKey: env("ANTHROPIC_API_KEY"),
            sentryDSN: env("SENTRY_DSN")
        )
    }
}
