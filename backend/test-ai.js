require('dotenv').config();
const OpenAI = require('openai');

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
  baseURL: process.env.OPENAI_BASE_URL,
  timeout: 60000,
  maxRetries: 0,
});

async function main() {
  const model = process.argv[2];

  // Без аргумента: показать список доступных моделей
  if (!model) {
    const list = await client.models.list();
    for await (const m of list) console.log(m.id);
    return;
  }

  // С аргументом: замерить время ответа этой модели
  const t = Date.now();
  try {
    const r = await client.chat.completions.create({
      model,
      reasoning_effort: 'low',
      messages: [{ role: 'user', content: 'Say hi in one short sentence' }],
    });
    console.log(Date.now() - t, 'ms:', r.choices[0].message.content);
  } catch (e) {
    console.log(Date.now() - t, 'ms ERROR', e.status, e.message);
  }
}

main().catch((e) => console.log('ERROR', e.status, e.message));