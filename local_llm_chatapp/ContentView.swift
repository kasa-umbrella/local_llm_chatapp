import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selection: Conversation?

    var body: some View {
        NavigationSplitView {
            ConversationListView(selection: $selection)
                .frame(minWidth: 220)
        } detail: {
            if let selection {
                ChatView(conversation: selection)
                    .id(selection.persistentModelID)
            } else {
                ContentUnavailableView("会話を選んでね",
                                       systemImage: "bubble.left.and.bubble.right",
                                       description: Text("左の一覧から選ぶか、新しい会話を作成してください。"))
            }
        }
        .frame(minWidth: 720, minHeight: 480)
    }
}
