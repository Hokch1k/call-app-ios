# Звонок Влад А4 для iOS

Приложение для видео-звонков и чата с персонажами.

## Установка

### Через GitHub Releases:
1. Откройте https://github.com/YOUR_USERNAME/call-app-ios/releases
2. Скачайте последний IPA файл
3. Откройте LiveContainer на iPhone
4. Добавьте IPA файл в LiveContainer
5. Запустите приложение

### Через LiveContainer:
1. Скачайте IPA файл из Releases
2. В LiveContainer нажмите "+"
3. Выберите скачанный IPA
4. Приложение появится на рабочем столе

## Функции

- 📞 Видео-звонки 9 персонажам
- 💬 Чат с AI (Kilo API)
- 🎬 Уникальные видео для каждого персонажа
- 🤖 Автоматические ответы через API

## Персонажи

| Персонаж | Описание |
|----------|----------|
| Тимофей Владимирович Кулямов | timofey.mp3 |
| Глеб Вячеславович Кораблёв | gleb.mp4 / poka.mp4 |
| Рональд Мерл Макнатт | makknat.mp4 |
| Lucky star | pupue.mp3 |
| A4 | a4.mp4 |
| Ильназ Ринатович Галявиев | shampur.mp3 |
| Кобилджон Алиев | golda.mp3 |
| Пантера | pantera.mp3 |
| Коч братан | kocha.mp3 |

## API

Используется бесплатный Kilo API:
- URL: https://ai-gateway.kilo.ai/api/v1/chat/completions
- Модель: kilo-auto/free
- Авторизация: не требуется

## Сборка

### Локально (нужен Mac и Xcode):
```bash
cd "Звонок Влад А4"
xcodebuild -scheme "Звонок Влад А4" -configuration Release archive
```

### Через GitHub Actions:
1. Запушьте код в GitHub репозиторий
2. Workflow автоматически соберёт IPA
3. IPA файл будет в Releases

## Требования

- iOS 18.0+
- iPhone с поддержкой LiveContainer
- Интернет для API и звонков
