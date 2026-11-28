
# Мой AI-помощник

Интеллектуальное мобильное чат-приложение на Flutter с использованием OpenAI API.

## Возможности приложения

- Общение с AI-помощником.
- Выбор роли AI: обычный помощник, учитель, программист, переводчик и консультант.
- Потоковая передача ответов (Streaming Response).
- Отображение времени сообщений.
- Индикатор генерации ответа AI.
- Создание новых диалогов.
- Просмотр истории переписки.
- Удаление и открытие сохранённых чатов.
- Локальное сохранение истории.
- Повторная отправка сообщения при ошибке.
- Обработка ошибок подключения и тайм-аутов.
- Административная панель со статистикой сообщений и диалогов.

## Технологии

### Mobile
- Flutter
- Dart
- Dio
- SharedPreferences
- Intl

### Backend
- Node.js
- Express.js
- OpenAI API
- SQLite
- Better-SQLite3
- dotenv
- express-rate-limit

## Структура проекта

```text
srsp12/
├── mobile/
│   └── lib/
│       ├── main.dart
│       ├── chat_screen.dart
│       ├── chat_history_screen.dart
│       ├── chat_storage.dart
│       ├── api_service.dart
│       ├── role_selection_screen.dart
│       └── admin_panel_screen.dart
│
├── backend/
│   ├── server.js
│   ├── database.js
│   ├── .env
│   └── package.json
│
└── README.md
```

## Запуск Backend

1. Перейти в папку backend.
2. Установить зависимости:

```bash
npm install
```

3. Создать файл `.env` и указать API-ключ:

```env
OPENAI_API_KEY=your_api_key_here
PORT=3000
```

4. Запустить сервер:

```bash
npm run dev
```

## Запуск Flutter

Перейти в папку mobile:

```bash
cd mobile
```

Установить зависимости:

```bash
flutter pub get
```

Запустить приложение:

```bash
flutter run
```

## API Endpoints

| Метод | Endpoint | Назначение |
|---|---|---|
| GET | / | Проверка сервера |
| POST | /api/chat | Отправка сообщения |
| POST | /api/chat/stream | Потоковый ответ AI |
| GET | /api/history/:conversationId | История диалога |
| GET | /api/admin/stats | Статистика приложения |

## Безопасность

- API-ключ хранится на Backend в `.env`.
- Файл `.env` исключён из Git через `.gitignore`.
- Настроено ограничение количества запросов.
- Backend проверяет входящие данные.

## Дополнительные функции

В проекте реализованы три расширенные функции:
1. Выбор роли AI.
2. Streaming Response.
3. Admin Panel.
