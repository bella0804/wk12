import Foundation

struct Message: Identifiable, Equatable {
    let id = UUID()
    let role: String // 必須是 "user" 或 "model"
    let text: String
}
