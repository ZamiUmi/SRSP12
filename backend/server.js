const express = require('express');
const rateLimit = require('express-rate-limit');
const cors = require('cors');
const fs = require('fs');
const path = require('path');
require('dotenv').config();
const OpenAI = require('openai');
const db = require('./database');

const app = express();
const PORT = process.env.PORT || 3000;
const MAX_MESSAGE_LENGTH = 4000;
const HISTORY_LIMIT = 20;

// apiKey не должен быть undefined, иначе SDK бросает ошибку при старте
const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY || 'missing',
  timeout: 45 * 1000,
  maxRetries: 0,
});

const ROLES = {
  teacher:
    'Ты опытный учитель. Объясняй сложные темы простыми словами, приводи понятные примеры.',
  programmer:
    'Ты помощник программиста. Помогай разбираться в коде, объясняй ошибки и предлагай решения.',
  translator:
    'Ты профессиональный переводчик. Переводи тексты точно, сохраняя смысл и стиль.',
  consultant:
    'Ты опытный консультант. Помогай анализировать ситуации, рассматривать варианты и принимать обдуманные решения. Объясняй преимущества и недостатки каждого варианта.',
  assistant:
    'Ты дружелюбный AI-помощник. Отвечай понятно, полезно и вежливо.',
};

// ---------- Подготовленные запросы (создаются один раз) ----------
const insertMessage = db.prepare(
  'INSERT INTO messages (conversation_id, role, content) VALUES (?, ?, ?)'
);
const selectLast = db.prepare(`
  SELECT role, content FROM (
    SELECT id, role, content FROM messages
    WHERE conversation_id = ?
    ORDER BY id DESC
    LIMIT ?
  ) ORDER BY id ASC
`);
const selectAll = db.prepare(`
  SELECT id, conversation_id, role, content, created_at
  FROM messages WHERE conversation_id = ? ORDER BY id ASC
`);
// Сохраняем пару сообщений атомарно, и только после успешного ответа AI
const savePair = db.transaction((conversationId, userText, aiText) => {
  insertMessage.run(conversationId, 'user', userText);
  insertMessage.run(conversationId, 'assistant', aiText);
});

// ---------- Middleware ----------
const chatLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20, // на время тестов можно поднять, например до 100
  message: { success: false, error: 'Слишком много запросов. Попробуйте позже.' },
  standardHeaders: true,
  legacyHeaders: false,
});

app.use(cors());
app.use(express.json({ limit: '100kb' }));

// Журнал запросов: консоль + файл requests.log
const logFile = path.join(__dirname, 'requests.log');
app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const line = `[${new Date().toISOString()}] ${req.method} ${req.originalUrl} ${res.statusCode} ${Date.now() - start}ms\n`;
    process.stdout.write(line);
    fs.appendFile(logFile, line, () => {});
  });
  next();
});

function adminAuth(req, res, next) {
  const token = process.env.ADMIN_TOKEN;
  if (!token || req.headers['x-admin-token'] !== token) {
    return res.status(401).json({ success: false, error: 'Unauthorized' });
  }
  next();
}

// ---------- Вспомогательные функции ----------
function keyConfigured() {
  const k = process.env.OPENAI_API_KEY;
  return !!k && k !== 'your_api_key_here';
}

// Проверка входных данных. Возвращает данные или отправляет ошибку и возвращает null
function validateChatRequest(req, res) {
  const { message, conversationId, role } = req.body || {};

  if (!message || typeof message !== 'string' || !message.trim()) {
    res.status(400).json({ success: false, error: 'Message is required' });
    return null;
  }
  if (message.length > MAX_MESSAGE_LENGTH) {
    res.status(400).json({ success: false, error: 'Message is too long' });
    return null;
  }
  if (!conversationId || typeof conversationId !== 'string' || conversationId.length > 100) {
    res.status(400).json({ success: false, error: 'Conversation ID is required' });
    return null;
  }
  if (!keyConfigured()) {
    res.status(503).json({ success: false, error: 'OpenAI API key is not configured' });
    return null;
  }
  return { message: message.trim(), conversationId, role };
}

function buildMessages(conversationId, role, userText) {
  const history = selectLast.all(conversationId, HISTORY_LIMIT);
  return [
    { role: 'system', content: ROLES[role] || ROLES.assistant },
    ...history,
    { role: 'user', content: userText },
  ];
}

function mapOpenAIError(e) {
  if (e.status === 401) return { status: 500, error: 'Server configuration error' };
  if (e.status === 429) return { status: 429, error: 'AI quota or rate limit exceeded' };
  if (e.name === 'APIConnectionTimeoutError') return { status: 504, error: 'AI request timed out' };
  return { status: 502, error: 'Failed to get AI response' };
}

// ---------- Маршруты ----------
app.get('/', (req, res) => {
  res.json({ success: true, message: 'My AI Assistant Backend is running!' });
});

app.post('/api/chat', chatLimiter, async (req, res) => {
  const data = validateChatRequest(req, res);
  if (!data) return;
  const { message, conversationId, role } = data;

  try {
    const completion = await openai.chat.completions.create({
      model: process.env.OPENAI_MODEL || 'gpt-4o-mini', reasoning_effort: 'low',
      messages: buildMessages(conversationId, role, message),
    });
    const reply = completion.choices[0].message.content || '';

    savePair(conversationId, message, reply);
    res.json({ success: true, reply, conversationId });
  } catch (error) {
    console.error('OpenAI error:', error.status, error.message);
    const { status, error: msg } = mapOpenAIError(error);
    res.status(status).json({ success: false, error: msg });
  }
});

app.post('/api/chat/stream', chatLimiter, async (req, res) => {
  const data = validateChatRequest(req, res);
  if (!data) return;
  const { message, conversationId, role } = data;

  let stream;
  let clientGone = false;
  res.on('close', () => {
    if (!res.writableEnded) {
      clientGone = true;
      if (stream && stream.controller) stream.controller.abort();
    }
  });

  try {
    const messages = buildMessages(conversationId, role, message);

    res.setHeader('Content-Type', 'text/event-stream; charset=utf-8');
    res.setHeader('Cache-Control', 'no-cache');
    res.setHeader('Connection', 'keep-alive');
    res.flushHeaders();

    stream = await openai.chat.completions.create({
      model: process.env.OPENAI_MODEL || 'gpt-4o-mini', reasoning_effort: 'low',
      stream: true,
      messages,
    });

    let fullReply = '';
    for await (const chunk of stream) {
      const content = chunk.choices[0]?.delta?.content || '';
      if (content) {
        fullReply += content;
        res.write(`data: ${JSON.stringify({ chunk: content })}\n\n`);
      }
    }

    if (!clientGone && fullReply) {
      savePair(conversationId, message, fullReply);
    }
    res.write('data: [DONE]\n\n');
    res.end();
  } catch (error) {
    if (clientGone) return;
    console.error('Streaming error:', error.status, error.message);
    const { status, error: msg } = mapOpenAIError(error);
    if (res.headersSent) {
      res.write(`data: ${JSON.stringify({ error: msg })}\n\n`);
      res.end();
    } else {
      res.status(status).json({ success: false, error: msg });
    }
  }
});

app.get('/api/history/:conversationId', (req, res) => {
  try {
    const messages = selectAll.all(req.params.conversationId);
    res.json({ success: true, conversationId: req.params.conversationId, messages });
  } catch (error) {
    console.error('History error:', error);
    res.status(500).json({ success: false, error: 'Failed to get chat history' });
  }
});

app.get('/api/admin/stats', adminAuth, (req, res) => {
  try {
    const count = (sql) => db.prepare(sql).get().count;
    res.json({
      success: true,
      stats: {
        totalMessages: count('SELECT COUNT(*) AS count FROM messages'),
        totalConversations: count(
          'SELECT COUNT(DISTINCT conversation_id) AS count FROM messages'
        ),
        userMessages: count("SELECT COUNT(*) AS count FROM messages WHERE role = 'user'"),
        aiMessages: count("SELECT COUNT(*) AS count FROM messages WHERE role = 'assistant'"),
      },
    });
  } catch (error) {
    console.error('Admin stats error:', error);
    res.status(500).json({ success: false, error: 'Failed to get admin statistics' });
  }
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server is running on port ${PORT}`);
});