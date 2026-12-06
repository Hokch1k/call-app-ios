import SwiftUI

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
            
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(messages.indices, id: \.self) { i in
                        Text(messages[i])
                            .padding()
                            .background(messages[i].hasPrefix("Вы:") ? Color.blue.opacity(0.3) : Color.gray.opacity(0.2))
                            .cornerRadius(12)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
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
        messages.append("Вы: \(messageText)")
        let userMessage = messageText
        messageText = ""
        
        Task {
            await callAPI(userMessage: userMessage)
        }
    }
    
    func callAPI(userMessage: String) async {
        guard let url = URL(string: "https://ai-gateway.kilo.ai/api/v1/chat/completions") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let systemPrompt = "Ты \(character.name). Отвечай кратко, дружелюбно, по-русски. Максимум 2-3 предложения."
        
        let messagesArray: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": userMessage]
        ]
        
        let body: [String: Any] = [
            "model": "kilo-auto/free",
            "messages": messagesArray,
            "max_tokens": 150
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                await MainActor.run {
                    messages.append("Ошибка API")
                }
                return
            }
            
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let firstChoice = choices.first,
               let message = firstChoice["message"] as? [String: Any],
               let content = message["content"] as? String {
                await MainActor.run {
                    messages.append("\(character.name): \(content)")
                }
            }
        } catch {
            await MainActor.run {
                messages.append("Ошибка: \(error.localizedDescription)")
            }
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
