import Foundation

enum CloudProvider: String, Codable, CaseIterable, Sendable {
    case openAI = "OpenAI"
    case groq = "Groq"
    case mistral = "Mistral"
    case openRouter = "OpenRouter"
    case custom = "OpenAI-compatible"

    var defaultBaseURL: String? {
        switch self {
        case .openAI: return "https://api.openai.com/v1"
        case .groq: return "https://api.groq.com/openai/v1"
        case .mistral: return "https://api.mistral.ai/v1"
        case .openRouter: return "https://openrouter.ai/api/v1"
        case .custom: return nil
        }
    }

    var defaultTranscriptionModel: String {
        switch self {
        case .openAI: return CloudTranscriptionModel.gptTranscribe.rawValue
        case .groq: return "whisper-large-v3-turbo"
        case .mistral: return "voxtral-mini-latest"
        case .openRouter: return ""
        case .custom: return ""
        }
    }

    var defaultTextModel: String {
        switch self {
        case .openAI: return OpenAIModelCatalog.defaultTextModel
        case .groq: return "llama-3.3-70b-versatile"
        case .mistral: return "mistral-small-latest"
        case .openRouter: return "openai/gpt-4o-mini"
        case .custom: return ""
        }
    }

    var apiKeyPlaceholder: String {
        switch self {
        case .openAI: return "sk-..."
        case .groq: return "gsk_..."
        case .mistral: return "Mistral API key"
        case .openRouter: return "sk-or-..."
        case .custom: return "API key"
        }
    }

    var apiKeysPageURL: URL? {
        switch self {
        case .openAI: return URL(string: "https://platform.openai.com/api-keys")
        case .groq: return URL(string: "https://console.groq.com/keys")
        case .mistral: return URL(string: "https://console.mistral.ai/api-keys")
        case .openRouter: return URL(string: "https://openrouter.ai/keys")
        case .custom: return nil
        }
    }

    var supportsAudioTranscriptions: Bool {
        self != .openRouter
    }

    var localizedTitle: String {
        switch self {
        case .openAI: return "OpenAI"
        case .groq: return "Groq"
        case .mistral: return "Mistral"
        case .openRouter: return "OpenRouter"
        case .custom: return L.tr("Custom", "Свой API")
        }
    }
}

struct CloudAPIConfiguration: Equatable, Sendable {
    var provider: CloudProvider = .openAI
    var customBaseURL: String = ""

    var isOpenAI: Bool { provider == .openAI }

    var resolvedBaseURL: String {
        provider.defaultBaseURL ?? customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func apiURL(path: String) throws -> URL {
        let value = resolvedBaseURL
        guard let base = URL(string: value),
              let scheme = base.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = base.host, !host.isEmpty,
              base.user == nil, base.password == nil, base.query == nil, base.fragment == nil
        else {
            throw TranscriptionError.networkError("Enter a valid API base URL, including the provider's API path (for example, https://provider.example/v1).")
        }
        return base.appendingPathComponent(path)
    }
}
