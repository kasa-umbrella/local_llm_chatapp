import Foundation
import Observation
import FoundationModels

/// Foundation Models の `LanguageModelSession` をラップし、
/// 1つの会話に対する応答生成（ストリーミング）を担う。
@MainActor
@Observable
final class ChatService {
    /// 生成中かどうか。UI のロックに使う。
    private(set) var isResponding = false
    /// 直近のエラー文言（あれば）。
    var errorMessage: String?

    private static let instructions = """
    あなたは親切で簡潔な日本語のアシスタントです。\
    ユーザーの質問に、分かりやすく丁寧に答えてください。
    """

    private var session: LanguageModelSession

    init() {
        session = LanguageModelSession(instructions: Self.instructions)
    }

    /// 会話を切り替えたときに、新しいセッションで文脈をリセットする。
    /// （MVP: LLM の文脈はセッション内のみ。保存済みメッセージは UI が真実とする）
    func reset() {
        session = LanguageModelSession(instructions: Self.instructions)
        errorMessage = nil
    }

    /// ユーザー発話を送信し、部分テキストを `onUpdate` に流しながら最終文字列を返す。
    @discardableResult
    func send(_ prompt: String, onUpdate: @escaping (String) -> Void) async -> String {
        errorMessage = nil
        isResponding = true
        defer { isResponding = false }

        do {
            var latest = ""
            let stream = session.streamResponse(to: prompt)
            for try await partial in stream {
                latest = partial.content
                onUpdate(latest)
            }
            return latest
        } catch {
            errorMessage = error.localizedDescription
            return ""
        }
    }
}
