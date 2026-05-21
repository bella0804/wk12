import Foundation

// 定義跟原本 ContentView 相容的訊息資料結構
struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let role: String // "user" 或 "assistant" (Groq 使用 assistant 代表 AI)
    let text: String
}

class GeminiService: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isLoading: Bool = false
    
    // 🔑 在這裡貼上你的 Groq API Key
    private let apiKey = "api key"
    
    // Groq 的 API 網址
    private let urlString = "https://api.groq.com/openai/v1/chat/completions"
    
    func sendMessage(text: String) async {
        // 1. 先把使用者的訊息加到畫面
        await MainActor.run {
            messages.append(ChatMessage(role: "user", text: text))
            isLoading = true
        }
        
        guard let url = URL(string: urlString) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // 2. 設定 Groq 專用的 Header
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        var apiMessages: [[String: Any]] = [
            
            ["role": "system", "content": "請使用「繁體中文（台灣）」"]
        ]
        
        let historyMessages = messages.suffix(4).map { msg -> [String: Any] in
            return [
                
                "role": (msg.role == "user") ? "user" : "assistant",
                "content": msg.text
            ]
        }
        apiMessages.append(contentsOf: historyMessages)
        
        // 4. 包裝 Groq 的 JSON 格式 (使用 llama3-8b 模型，速度極快)
        //  修正後的新寫法（換成 3.1 版本）
        let body: [String: Any] = [
            "model": "llama-3.1-8b-instant", // 💡 改用這個模型
            "messages": apiMessages
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                let errorLog = String(data: data, encoding: .utf8) ?? "未知錯誤"
                print("伺服器錯誤代碼: \(httpResponse.statusCode), 詳情: \(errorLog)")
                await MainActor.run { isLoading = false }
                return
            }
            
            // 5. 解析 Groq 回傳的 JSON 結構
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let firstChoice = choices.first,
               let message = firstChoice["message"] as? [String: Any],
               let aiText = message["content"] as? String {
                
                // 6. 把 AI 的回覆更新到畫面
                await MainActor.run {
                    messages.append(ChatMessage(role: "model", text: aiText.trimmingCharacters(in: .whitespacesAndNewlines)))
                    isLoading = false
                }
            } else {
                print("JSON 解析失敗")
                await MainActor.run { isLoading = false }
            }
            
        } catch {
            print("網路請求失敗: \(error.localizedDescription)")
            await MainActor.run { isLoading = false }
        }
    }
}
