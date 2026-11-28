
const Database = require('better-sqlite3');
const path = require('path');

// Создаём или открываем базу данных
const db = new Database(path.join(__dirname, 'chat_history.db'));

// Создаём таблицу сообщений
db.exec(`
  CREATE TABLE IF NOT EXISTS messages (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    conversation_id TEXT NOT NULL,
    role TEXT NOT NULL,
    content TEXT NOT NULL,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
  )
`);

console.log('SQLite database connected successfully!');

module.exports = db;
