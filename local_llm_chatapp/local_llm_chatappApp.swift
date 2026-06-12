import SwiftUI
import SwiftData

@main
struct local_llm_chatappApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Conversation.self, ChatMessage.self])
        .windowStyle(.titleBar)
    }
}
