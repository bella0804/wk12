import SwiftUI

struct ContentView: View {
    // 宣告並監聽服務層的變化
    @StateObject private var geminiService = GeminiService()
    @State private var inputText: String = ""
    
    var body: some View {
        VStack {
            
            HStack {
                Spacer()
                Text("你的小聰明")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(.vertical, 12)
            .background(Color.purple.opacity(0.15))
            
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(geminiService.messages) { message in
                            HStack(alignment: .top, spacing: 10){
                                
                                if message.role == "model" {
                                            Image("qq")
                                                .font(.system(size: 16))
                                                .foregroundColor(.indigo)
                                                .frame(width: 28, height: 28)
                                                .background(Color.gray.opacity(0.1))
                                                .clipShape(Circle())
                                        } else {
                                            Spacer(minLength: 50) // 如果是使用者的訊息，左邊留白，讓訊息靠右
                                        }
                                
                                if message.role == "user" { Spacer() }
                                
                                Text(message.text)
                                    .padding(11)
                                //  新的紫色系對話泡泡背景
                                .background(
                                    message.role == "user" ?
                                    // 💡 使用者訊息：從亮紫色到柔紫色的華麗漸層
                                    LinearGradient(
                                        gradient: Gradient(colors: [Color.purple, Color.purple.opacity(0.75)]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ) :
                                    // 💡 AI 訊息：淡淡的紫灰色，既能融入紫色主題，又不會跟使用者訊息搶視覺焦點
                                    LinearGradient(
                                        gradient: Gradient(colors: [Color.purple.opacity(0.08), Color.purple.opacity(0.12)]),
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                    .foregroundColor(message.role == "user" ? .white : .primary)
                                    .cornerRadius(12)
                                    // 限制訊息最大寬度，避免排版爆掉
                                    .frame(maxWidth: 260, alignment: message.role == "user" ? .trailing : .leading)
                                
                                if message.role == "model" { Spacer() }
                            }
                            .id(message.id) // 用於自動滾動的錨點
                        }
                        
                        // 載入中的進度條
                        // 💡 換成 Messenger 風格的跳動點點
                        if geminiService.isLoading {
                            typingIndicatorView()
                        }
                    }
                    .padding()
                }
                // 當對話紀錄有增加時，自動下滾到最新訊息
                .onChange(of: geminiService.messages) { _ in
                    if let lastMessage = geminiService.messages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            Divider()
                .background(Color.purple.opacity(0.3)) // 讓分隔線變成淡淡的紫
            
            // 底部輸入框與發送鈕
            //  新的紫色系底部輸入區域
            HStack(spacing: 12) {
                // 1. 膠囊造型的輸入框
                HStack {
                    TextField("輸入訊息...", text: $inputText)
                        .textFieldStyle(PlainTextFieldStyle()) // 去掉原本生硬的白框
                        .font(.body)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                }
                .background(Color(.systemBackground)) // 輸入框內保持乾淨的白/黑底
                .cornerRadius(20)
                .overlay(
                    // 💡 紫色美化點：加上淡淡的紫色圓角外框
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.purple.opacity(0.4), lineWidth: 1.5)
                )
                
                // 2. 現代化圓形發送按鈕
                Button(action: {
                    let textToSend = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !textToSend.isEmpty else { return }
                    
                    inputText = "" // 清空輸入框
                    
                    Task {
                        await geminiService.sendMessage(text: textToSend)
                    }
                }) {
                    // 💡 紫色美化點：改用更現代的圓圈箭頭，並根據是否有輸入文字來變色
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 30))
                        // 有打字時亮起飽滿的紫色，沒打字或載入中時變淡淡的灰紫色
                        .foregroundColor(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || geminiService.isLoading ? Color.purple.opacity(0.3) : Color.purple)
                }
                .buttonStyle(PlainButtonStyle()) // 移除 Mac 的預設按鈕外框
                .disabled(geminiService.isLoading || inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(Color.purple.opacity(0.08)) // 💡 紫色美化點：整個底部區域襯上極淡的紫色底色，呼應標題列
        }
    }
    // 💡 新增：三個小點點輪流跳動的動態元件
    @ViewBuilder
    private func typingIndicatorView() -> some View {
        HStack(alignment: .top, spacing: 10) {
            // AI 的頭貼（沿用你原本設定的 qq 圖片）
            Image("qq")
                .font(.system(size: 16))
                .foregroundColor(.indigo)
                .frame(width: 28, height: 28)
                .background(Color.gray.opacity(0.1))
                .clipShape(Circle())
            
            // 點點泡泡
            HStack(spacing: 6) {
                // 我們用三個獨立的圓點，並給它們不同的動態延遲
                typingDot(delay: 0.0)
                typingDot(delay: 0.2)
                typingDot(delay: 0.4)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            // 沿用你美麗的 AI 淡紫色背景
            .background(
                LinearGradient(gradient: Gradient(colors: [Color.purple.opacity(0.08), Color.purple.opacity(0.12)]), startPoint: .top, endPoint: .bottom)
            )
            .cornerRadius(16)
            
            Spacer() // 讓 AI 的輸入狀態靠左
        }
    }

    
    
    
    // 💡 輔助元件：單個會上下跳動的小圓點
    struct typingDot: View {
        let delay: Double
        @State private var moveUp = false
        
        var body: some View {
            Circle()
                .frame(width: 6, height: 6)
                .foregroundColor(Color.purple.opacity(0.6)) // 紫色點點
                .offset(y: moveUp ? -6 : 0) // 控制上下位移
                .onAppear {
                    // 讓點點一出現就開始無限循環跳動
                    withAnimation(
                        Animation.easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(delay) // 👈 關鍵：利用時間差做出波浪感
                    ) {
                        moveUp.toggle()
                    }
                }
        }
    }
}
