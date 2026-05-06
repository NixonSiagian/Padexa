//
//  SupabaseService.swift
//  Padexa
//

import Foundation
import Supabase

enum SupabaseConfigError: LocalizedError {
    case missingValue(String)

    var errorDescription: String? {
        switch self {
        case let .missingValue(key):
            return "Missing required configuration value: \(key)."
        }
    }
}

struct SupabaseConfig {
    let url: URL
    let anonKey: String

    static func load() throws -> SupabaseConfig {
        guard let urlString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
              !urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SupabaseConfigError.missingValue("SUPABASE_URL")
        }

        guard let anonKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
              !anonKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SupabaseConfigError.missingValue("SUPABASE_ANON_KEY")
        }

        guard let url = URL(string: urlString) else {
            throw SupabaseConfigError.missingValue("SUPABASE_URL")
        }

        return SupabaseConfig(url: url, anonKey: anonKey)
    }
}

final class SupabaseService {
    static let shared = SupabaseService()

    let client: SupabaseClient

    private init() {
        do {
            let config = try SupabaseConfig.load()
            client = SupabaseClient(
                supabaseURL: config.url,
                supabaseKey: config.anonKey
            )
        } catch {
            fatalError((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
        }
    }
}
