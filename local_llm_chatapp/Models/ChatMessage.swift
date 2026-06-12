import Foundation
import SwiftData

/// 発話者の役割。SwiftData には文字列で保存し、ここで enum に橋渡しする。
enum ChatRole: String, Codable {
    case user
    case assistant
}

@Model
final class ChatMessage {
    /// `ChatRole` の rawValue。永続化用。
    var roleRaw: String
    var text: String
    var createdAt: Date
    /// 生成画像（PNG）。大きいので外部ストレージに逃がす。
    @Attribute(.externalStorage) var imageData: Data?
    /// 所属する会話への逆参照。
    var conversation: Conversation?

    init(role: ChatRole, text: String, createdAt: Date = Date(), imageData: Data? = nil) {
        self.roleRaw = role.rawValue
        self.text = text
        self.createdAt = createdAt
        self.imageData = imageData
    }

    var role: ChatRole {
        get { ChatRole(rawValue: roleRaw) ?? .assistant }
        set { roleRaw = newValue.rawValue }
    }
}
