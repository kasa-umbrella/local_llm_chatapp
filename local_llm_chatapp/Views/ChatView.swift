import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var context
    let conversation: Conversation

    @State private var chat = ChatService()
    @State private var imageGen = ImageGenService()
    @State private var input = ""
    @State private var streamingText = ""
    @State private var status: ModelStatus = .available

    var body: some View {
        VStack(spacing: 0) {
            if case .unavailable(let message) = status {
                unavailableBanner(message)
            }
            messageList
            Divider()
            inputBar
        }
        .navigationTitle(conversation.title)
        .onAppear {
            status = ModelAvailability.current()
            chat.reset()
        }
    }

    // MARK: - Subviews

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(conversation.sortedMessages) { msg in
                        MessageBubbleView(role: msg.role, text: msg.text, imageData: msg.imageData)
                            .id(msg.persistentModelID)
                    }
                    if chat.isResponding {
                        MessageBubbleView(role: .assistant,
                                          text: streamingText.isEmpty ? "…" : streamingText)
                            .id("streaming")
                    }
                    if imageGen.isGenerating {
                        MessageBubbleView(role: .assistant, text: "🎨 画像を生成中…")
                            .id("generating")
                    }
                }
                .padding()
            }
            .onChange(of: conversation.messages.count) { scrollToBottom(proxy) }
            .onChange(of: streamingText) { scrollToBottom(proxy) }
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("メッセージを入力…", text: $input, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...6)
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .onSubmit(send)
                .disabled(!status.isAvailable || chat.isResponding || imageGen.isGenerating)

            Button(action: sendImage) {
                Image(systemName: "photo.badge.plus")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .help("入力テキストから画像を生成")

            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .keyboardShortcut(.return, modifiers: [])
        }
        .padding(10)
    }

    private func unavailableBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message).font(.callout)
            Spacer()
        }
        .padding(10)
        .background(Color.yellow.opacity(0.18))
    }

    // MARK: - Logic

    private var canSend: Bool {
        status.isAvailable
        && !chat.isResponding
        && !imageGen.isGenerating
        && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canSend, !text.isEmpty else { return }
        input = ""

        let userMsg = ChatMessage(role: .user, text: text)
        userMsg.conversation = conversation
        context.insert(userMsg)

        // 最初の発話で会話タイトルを付ける
        if conversation.title == "新しい会話" {
            conversation.title = String(text.prefix(24))
        }

        streamingText = ""
        Task {
            let final = await chat.send(text) { partial in
                streamingText = partial
            }
            if !final.isEmpty {
                let assistantMsg = ChatMessage(role: .assistant, text: final)
                assistantMsg.conversation = conversation
                context.insert(assistantMsg)
            }
            streamingText = ""
        }
    }

    private func sendImage() {
        let prompt = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canSend, !prompt.isEmpty else { return }
        input = ""

        let userMsg = ChatMessage(role: .user, text: prompt)
        userMsg.conversation = conversation
        context.insert(userMsg)

        if conversation.title == "新しい会話" {
            conversation.title = String(prompt.prefix(24))
        }

        Task {
            let data = await imageGen.generate(prompt: prompt)
            let assistantMsg: ChatMessage
            if let data {
                assistantMsg = ChatMessage(role: .assistant, text: "", imageData: data)
            } else {
                assistantMsg = ChatMessage(role: .assistant,
                                           text: imageGen.errorMessage ?? "画像を生成できませんでした。")
            }
            assistantMsg.conversation = conversation
            context.insert(assistantMsg)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if chat.isResponding {
                proxy.scrollTo("streaming", anchor: .bottom)
            } else if let last = conversation.sortedMessages.last {
                proxy.scrollTo(last.persistentModelID, anchor: .bottom)
            }
        }
    }
}
