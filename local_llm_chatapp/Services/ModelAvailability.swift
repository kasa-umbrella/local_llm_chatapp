import Foundation
import FoundationModels

/// オンデバイスモデルの利用可否を、UI で扱いやすい形にまとめたもの。
enum ModelStatus: Equatable {
    case available
    case unavailable(String)

    var isAvailable: Bool {
        if case .available = self { return true }
        return false
    }
}

@MainActor
enum ModelAvailability {
    /// 現在のモデル状態を取得する。
    static func current() -> ModelStatus {
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            return .available
        case .unavailable(let reason):
            switch reason {
            case .deviceNotEligible:
                return .unavailable("このMacはApple Intelligenceに対応していません。")
            case .appleIntelligenceNotEnabled:
                return .unavailable("「システム設定 > Apple Intelligence & Siri」からオンにしてください。")
            case .modelNotReady:
                return .unavailable("モデルを準備中です。少し待ってから、もう一度試してください。")
            @unknown default:
                return .unavailable("オンデバイスモデルが利用できません。")
            }
        }
    }
}
