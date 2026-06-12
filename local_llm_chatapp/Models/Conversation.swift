import Foundation
import SwiftData

@Model
final class Conversation {
    var title: String
    var createdAt: Date

    /// 会話を削除したらメッセージも連鎖削除する。
    @Relationship(deleteRule: .cascade, inverse: \ChatMessage.conversation)
    var messages: [ChatMessage]

    init(title: String = "新しい会話", createdAt: Date = Date()) {
        self.title = title
        self.createdAt = createdAt
        self.messages = []
    }

    /// 時系列に並べたメッセージ。
    var sortedMessages: [ChatMessage] {
        messages.sorted { $0.createdAt < $1.createdAt }
    }
}
