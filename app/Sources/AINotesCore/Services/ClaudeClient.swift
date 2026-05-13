import Foundation

/// Anthropic Messages API 의 최소 클라이언트.
/// 외부 SDK 의존 없이 URLSession 으로 직접 호출. 프롬프트 캐싱 사용.
public actor ClaudeClient {
    public struct Config: Sendable {
        public var apiKey: String
        public var baseURL: URL
        public var anthropicVersion: String

        public init(
            apiKey: String,
            baseURL: URL = URL(string: "https://api.anthropic.com/v1")!,
            anthropicVersion: String = "2023-06-01"
        ) {
            self.apiKey = apiKey
            self.baseURL = baseURL
            self.anthropicVersion = anthropicVersion
        }
    }

    public struct Message: Sendable {
        public var role: String         // "user" | "assistant"
        public var content: String
        public init(role: String, content: String) {
            self.role = role
            self.content = content
        }
    }

    public struct Response: Sendable {
        public let text: String
        public let inputTokens: Int
        public let outputTokens: Int
    }

    private let config: Config
    private let session: URLSession

    public init(config: Config, session: URLSession = .shared) {
        self.config = config
        self.session = session
    }

    /// systemBlocks: 첫 블록은 캐시 처리되도록 cache_control 자동 적용.
    public func generate(
        model: String,
        systemBlocks: [String],
        messages: [Message],
        maxTokens: Int,
        temperature: Double
    ) async throws -> Response {
        let url = config.baseURL.appendingPathComponent("messages")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue(config.anthropicVersion, forHTTPHeaderField: "anthropic-version")
        req.setValue("prompt-caching-2024-07-31", forHTTPHeaderField: "anthropic-beta")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "temperature": temperature,
            "system": systemBlocks.enumerated().map { idx, text -> [String: Any] in
                var block: [String: Any] = ["type": "text", "text": text]
                if idx == 0 { block["cache_control"] = ["type": "ephemeral"] }
                return block
            },
            "messages": messages.map { ["role": $0.role, "content": $0.content] }
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw VaultError.apiError("no http response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "<binary>"
            throw VaultError.apiError("status \(http.statusCode): \(msg)")
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        let contentArr = json["content"] as? [[String: Any]] ?? []
        let text = contentArr
            .compactMap { $0["text"] as? String }
            .joined(separator: "\n")
        let usage = json["usage"] as? [String: Any] ?? [:]
        let inT = (usage["input_tokens"] as? Int) ?? 0
        let outT = (usage["output_tokens"] as? Int) ?? 0
        return Response(text: text, inputTokens: inT, outputTokens: outT)
    }
}
