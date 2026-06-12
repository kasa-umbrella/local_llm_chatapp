import SwiftUI
import SwiftData

struct ConversationListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Conversation.createdAt, order: .reverse) private var conversations: [Conversation]
    @Binding var selection: Conversation?

    /// 削除確認の対象。nil でなければダイアログを表示する。
    @State private var pendingDeletion: Conversation?

    var body: some View {
        List(selection: $selection) {
            ForEach(conversations) { conv in
                VStack(alignment: .leading, spacing: 2) {
                    Text(conv.title)
                        .lineLimit(1)
                    Text(conv.createdAt, format: .dateTime.month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .tag(conv)
                .contextMenu {
                    Button(role: .destructive) {
                        pendingDeletion = conv
                    } label: {
                        Label("削除", systemImage: "trash")
                    }
                }
            }
            .onDelete(perform: requestDelete)
        }
        .navigationTitle("会話")
        .toolbar {
            ToolbarItem {
                Button(action: addConversation) {
                    Label("新規会話", systemImage: "square.and.pencil")
                }
            }
        }
        .overlay {
            if conversations.isEmpty {
                ContentUnavailableView("会話がありません", systemImage: "bubble.left",
                                       description: Text("右上の鉛筆から始めてね。"))
            }
        }
        // Delete / Backspace キーで選択中の会話を削除要求
        .onDeleteCommand(perform: selection == nil ? nil : requestDeleteSelection)
        .alert("この会話を削除しますか？", isPresented: showDeleteAlert, presenting: pendingDeletion) { conv in
            Button("削除", role: .destructive) { confirmDelete(conv) }
            Button("キャンセル", role: .cancel) { pendingDeletion = nil }
        } message: { conv in
            Text("「\(conv.title)」と、その中のメッセージがすべて削除されます。この操作は取り消せません。")
        }
    }

    // MARK: - Actions

    private func addConversation() {
        let conv = Conversation()
        context.insert(conv)
        selection = conv
    }

    /// スワイプ削除（行インデックス）からの削除要求。
    private func requestDelete(at offsets: IndexSet) {
        if let index = offsets.first {
            pendingDeletion = conversations[index]
        }
    }

    /// 選択中の会話の削除要求（キーボード）。
    private func requestDeleteSelection() {
        pendingDeletion = selection
    }

    /// 確認後の実削除。cascade で配下のメッセージも消える。
    private func confirmDelete(_ conv: Conversation) {
        if selection == conv { selection = nil }
        context.delete(conv)
        pendingDeletion = nil
    }

    private var showDeleteAlert: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { if !$0 { pendingDeletion = nil } }
        )
    }
}
