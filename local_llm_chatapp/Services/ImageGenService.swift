import AppKit
import Foundation
import ImagePlayground
import Observation

/// Image Playground の `ImageCreator` をラップし、
/// テキストプロンプトからのオンデバイス画像生成を担う。
@MainActor
@Observable
final class ImageGenService {
    /// 生成中かどうか。UI のロックに使う。
    private(set) var isGenerating = false
    /// 直近のエラー文言（あれば）。
    var errorMessage: String?

    /// プロンプトから画像を1枚生成し、PNG データを返す。失敗時は nil。
    func generate(prompt: String) async -> Data? {
        errorMessage = nil
        isGenerating = true
        defer { isGenerating = false }

        do {
            let creator = try await ImageCreator()
            let style = creator.availableStyles.first ?? .illustration
            let generations = creator.images(for: [.text(prompt)], style: style, limit: 1)
            for try await generation in generations {
                return pngData(from: generation.cgImage)
            }
            errorMessage = "画像を生成できませんでした。"
        } catch ImageCreator.Error.notSupported {
            errorMessage = "このMacでは画像生成（Image Playground）が利用できません。"
        } catch {
            errorMessage = error.localizedDescription
        }
        return nil
    }

    private func pngData(from cgImage: CGImage) -> Data? {
        NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
    }
}
