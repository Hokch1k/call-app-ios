import SwiftUI
import os
import AVFoundation
import Combine

// MARK: - Models

struct CharacterModel: Identifiable, Codable {
    let id: Int
    let name: String
    let avatarURL: String
    let ringtoneName: String
}

// MARK: - Main App

@main
struct CallApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - Content View

struct ContentView: View {
    let characters: [CharacterModel] = [
        CharacterModel(id: 1, name: "Тимофей Владимирович Кулямов", avatarURL: "https://avatar.iran.liara.run/public/boy/1.jpg", ringtoneName: "timofey"),
        CharacterModel(id: 2, name: "Глеб Вячеславович Кораблёв", avatarURL: "https://avatar.iran.liara.run/public/boy/2.jpg", ringtoneName: "gleb"),
        CharacterModel(id: 3, name: "Рональд Мерл Макнатт", avatarURL: "https://avatar.iran.liara.run/public/boy/3.jpg", ringtoneName: "ronni"),
        CharacterModel(id: 4, name: "Lucky star", avatarURL: "https://avatar.iran.liara.run/public/boy/4.jpg", ringtoneName: "lucky"),
        CharacterModel(id: 5, name: "A4", avatarURL: "https://avatar.iran.liara.run/public/boy/5.jpg", ringtoneName: "a4"),
        CharacterModel(id: 6, name: "Ильназ Ринатович Галявиев", avatarURL: "https://avatar.iran.liara.run/public/boy/6.jpg", ringtoneName: "ilnaz"),
        CharacterModel(id: 7, name: "Кобилджон Алиев", avatarURL: "https://avatar.iran.liara.run/public/boy/7.jpg", ringtoneName: "kobils"),
        CharacterModel(id: 8, name: "Пантера", avatarURL: "https://avatar.iran.liara.run/public/boy/8.jpg", ringtoneName: "pantera"),
        CharacterModel(id: 9, name: "Коч братан", avatarURL: "https://avatar.iran.liara.run/public/boy/9.jpg", ringtoneName: "koch")
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    ForEach(characters) { character in
                        NavigationLink(destination: ChatView(character: character)) {
                            VStack {
                                AsyncImage(url: URL(string: character.avatarURL)) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Image(systemName: "person.circle.fill").foregroundColor(.blue).font(.system(size: 40))
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                                Text(character.name).font(.caption).multilineTextAlignment(.center)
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

// MARK: - Chat View

struct ChatView: View {
    let character: CharacterModel
    @State private var messageText = ""
    @State private var messages: [String] = []
    @State private var isCalling = false
    @State private var isInCall = false
    @State private var scrollToBottom = false
    @State private var errorMessage = ""
    
    private let logger = Logger(subsystem: "com.call.app.ios", category: "ChatView")
    private let model = "nvidia/nemotron-3.5-super-vl:free"
    
    var body: some View {
        VStack {
            // Header with avatar and call button
            HStack {
                AsyncImage(url: URL(string: character.avatarURL)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "person.circle.fill").foregroundColor(.blue)
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
                
                Text(character.name).font(.headline).lineLimit(1)
                Spacer()
                
                Button(action: { isCalling = true }) {
                    Image(systemName: "phone.fill").foregroundColor(.green).font(.title2)
                }
                .disabled(isInCall)
            }
            .padding()
            
            // Messages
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
                        if !errorMessage.isEmpty {
                            Text("⚠️ \(errorMessage)").foregroundColor(.red).padding()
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
            
            // Input
            HStack {
                TextField("Введите сообщение", text: $messageText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(action: sendMessage) {
                    Text("Отправить").foregroundColor(.blue)
                }
            }
            .padding()
        }
        .sheet(isPresented: $isCalling) {
            CallScreen(character: character, isInCall: $isInCall)
        }
    }
    
    func sendMessage() {
        guard !messageText.isEmpty else { return }
        let userMessage = messageText
        messageText = ""
        errorMessage = ""
        
        logger.info("Sending message: \(userMessage)")
        messages.append("Вы: \(userMessage)")
        
        Task {
            await callAPI(userMessage: userMessage)
        }
    }
    
    func callAPI(userMessage: String) async {
        logger.info("Calling API with model: \(model)")
        
        guard let url = URL(string: "https://ai-gateway.kilo.ai/api/v1/chat/completions") else {
            await MainActor.run { errorMessage = "Неверный URL" }
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Не отправляем Authorization — используем бесплатный доступ
        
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
                await MainActor.run { errorMessage = "Нет ответа от сервера" }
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
                } else {
                    await MainActor.run { errorMessage = "Неверный формат ответа" }
                }
            } else if httpResponse.statusCode == 401 {
                await MainActor.run { errorMessage = "Требуется авторизация (401). Проверьте API ключ." }
            } else if httpResponse.statusCode == 404 {
                await MainActor.run { errorMessage = "Модель не найдена (404)" }
            } else if httpResponse.statusCode == 429 {
                await MainActor.run { errorMessage = "Модель перегружена. Попробуйте позже." }
            } else {
                await MainActor.run { errorMessage = "Ошибка API: \(httpResponse.statusCode)" }
            }
        } catch {
            await MainActor.run { errorMessage = "Ошибка сети: \(error.localizedDescription)" }
            logger.error("Network error: \(error.localizedDescription)")
        }
    }
}

// MARK: - Call Screen

struct CallScreen: View {
    let character: CharacterModel
    @Binding var isInCall: Bool
    @State private var callState: String = "Вызов..."
    @State private var timerText: String = "00:00"
    @State private var timer: Timer?
    @State private var seconds: Int = 0
    @State private var isMuted: Bool = false
    @State private var isCameraOn: Bool = false
    @State private var showControls: Bool = false
    
    private let logger = Logger(subsystem: "com.call.app.ios", category: "CallScreen")
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Avatar
            AsyncImage(url: URL(string: character.avatarURL)) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Image(systemName: "person.circle.fill").foregroundColor(.blue).font(.system(size: 60))
            }
            .frame(width: 150, height: 150)
            .clipShape(Circle())
            .shadow(radius: 10)
            
            Text(character.name).font(.title).fontWeight(.bold)
            Text(callState).font(.headline).foregroundColor(.gray)
            Text(timerText).font(.title2).monospacedDigit()
            
            Spacer()
            
            // Controls
            if showControls {
                HStack(spacing: 48) {
                    // Mute
                    Button(action: { isMuted.toggle() }) {
                        Image(systemName: isMuted ? "mic.slash.fill" : "mic.fill")
                            .foregroundColor(isMuted ? .red : .white)
                            .font(.title2)
                            .frame(width: 60, height: 60)
                            .background(Color.gray.opacity(0.3))
                            .clipShape(Circle())
                    }
                    
                    // Camera
                    Button(action: { isCameraOn.toggle() }) {
                        Image(systemName: isCameraOn ? "video.fill" : "video.slash.fill")
                            .foregroundColor(isCameraOn ? .green : .white)
                            .font(.title2)
                            .frame(width: 60, height: 60)
                            .background(Color.gray.opacity(0.3))
                            .clipShape(Circle())
                    }
                    
                    // End call
                    Button(action: {
                        timer?.invalidate()
                        isInCall = false
                    }) {
                        Image(systemName: "phone.down.fill")
                            .foregroundColor(.white)
                            .font(.title2)
                            .frame(width: 70, height: 70)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                }
                .padding(.bottom, 48)
            }
        }
        .onAppear {
            callState = "Соединение..."
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                callState = "Разговор"
                startTimer()
                showControls = true
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
    }
    
    func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            seconds += 1
            let mins = seconds / 60
            let secs = seconds % 60
            timerText = String(format: "%02d:%02d", mins, secs)
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
}
