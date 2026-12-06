import SwiftUI
import os

struct Character: Identifiable, Codable {
    let id: Int
    let name: String
    let avatarName: String
}

struct ContentView: View {
    let characters: [Character] = [
        Character(id: 1, name: "Тимофей Владимирович Кулямов", avatarName: "timofey"),
        Character(id: 2, name: "Глеб Вячеславович Кораблёв", avatarName: "gleb"),
        Character(id: 3, name: "Рональд Мерл Макнатт", avatarName: "ronni"),
        Character(id: 4, name: "Lucky star", avatarName: "pupue"),
        Character(id: 5, name: "A4", avatarName: "a4"),
        Character(id: 6, name: "Ильназ Ринатович Галявиев", avatarName: "koch"),
        Character(id: 7, name: "Кобилджон Алиев", avatarName: "golda"),
        Character(id: 8, name: "Пантера", avatarName: "pantera"),
        Character(id: 9, name: "Коч братан", avatarName: "kocha")
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(characters) { character in
                        NavigationLink(destination: ChatView(character: character)) {
                            VStack {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 80, height: 80)
                                    .foregroundColor(.blue)
                                Text(character.name)
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                            }
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Звонок Влад А4")
        }
    }
}

struct ChatView: View {
    let character: Character
    @State private var messageText = ""
    @State private var messages: [String] = []
    @State private var isCalling = false
    @State private var scrollToBottom = false
    
    private let logger = Logger(subsystem: "com.call.app.ios", category: "ChatView")
    private let model = "nvidia/nemotron-350b-ultra-550b-a55b:free"
    
    var body: some View {
        VStack {
            HStack {
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .frame(width: 60, height: 60)
                    .foregroundColor(.blue)
                Text(character.name)
                    .font(.headline)
                Spacer()
                Button(action: { isCalling = true }) {
                    Image(systemName: "phone.fill")
                        .foregroundColor(.green)
                }
            }
            .padding()
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { index, message in
                            Text(message)
                                .id(index)
                                .padding()
                                .background(message.hasPrefix("Вы:") ? Color.blue.opacity(0.3) : Color.gray.opacity(0.2))
                                .cornerRadius(12)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .onChange(of: messages) { _, _ in
                        scrollToBottom = true
                    }
                    .onChange(of: scrollToBottom) { _, newValue in
                        if newValue, let lastIndex = messages.indices.last {
                            withAnimation {
                                proxy.scrollTo(lastIndex, anchor: .bottom)
                            }
                            scrollToBottom = false
                        }
                    }
                }
            }
            
            HStack {
                TextField("Введите сообщение", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(action: sendMessage) {
                    Text("Отправить")
                        .foregroundColor(.blue)
                }
            }
            .padding()
        }
        .alert("Видео-звонок", isPresented: $isCalling) {
            Button("Принять", role: .none) { }
            Button("Отклонить", role: .cancel) { }
        } message: {
            Text("Входящий вызов от \(character.name)")
        }
    }
    
    func sendMessage() {
        guard !messageText.isEmpty else { return }
        let userMessage = messageText
        messageText = ""
        
        logger.info("Sending message: \(userMessage)")
        messages.append("Вы: \(userMessage)")
        
        Task {
            await callAPI(userMessage: userMessage)
        }
    }
    
    func callAPI(userMessage: String) async {
        logger.info("Calling API with model: \(model)")
        guard let url = URL(string: "https://ai-gateway.kilo.ai/api/v1/chat/completions") else {
            logger.error("Invalid URL")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let systemPrompt = "Ты \(character.name). Отвечай кратко, дружелюбно, по-русски. Максимум 2-3 предложения."
        
        let messagesArray: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userMessage]
        ]
        
        let body: [String: Any] = [
            "model": model,
            "messages": messagesArray,
            "max_tokens": 150
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                await MainActor.run {
                    messages.append("Ошибка API")
                }
                return
            }
            
            logger.info("Response status: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode == 200 {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = json["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let message = firstChoice["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    logger.info("Response received: \(content.prefix(50))...")
                    await MainActor.run {
                        messages.append("\(character.name): \(content)")
                        scrollToBottom = true
                    }
                }
            } else if httpResponse.statusCode == 429 {
                await MainActor.run {
                    messages.append("Модель перегружена. Попробуйте позже.")
                }
                logger.warning("Rate limited")
            } else {
                await MainActor.run {
                    messages.append("Ошибка API: \(httpResponse.statusCode)")
                }
                logger.error("HTTP error: \(httpResponse.statusCode)")
            }
        } catch {
            await MainActor.run {
                messages.append("Ошибка: \(error.localizedDescription)")
            }
            logger.error("Network error: \(error.localizedDescription)")
        }
    }
}

@main
struct CallApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
