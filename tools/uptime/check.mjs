// Opens each public address from outside our server and messages the team's phone when one stops answering, and once
// when all are back. Run every 10 minutes by .github/workflows/uptime.yml. Exits 1 while something is down.
import { pathToFileURL } from 'node:url';

export const TARGETS = {
  'API': 'https://api.prep404.app/health',
  'database': 'https://api.prep404.app/api/v2/catalog/batches', // answered from Postgres, unlike /health
  'website': 'https://prep404.app',
  'student app': 'https://app.prep404.app',
  'admin': 'https://admin.prep404.app',
  'staff': 'https://staff.prep404.app',
  'mentor': 'https://mentor.prep404.app',
  'payments': 'https://pay.prep404.app',
};

const wait = (ms) => new Promise((done) => setTimeout(done, ms));

async function isUp(url, fetchImpl, pause) {
  for (let i = 0; i < 3; i++) {
    if (i) await pause(10_000);
    try { if ((await fetchImpl(url, { signal: AbortSignal.timeout(15_000) })).ok) return true; } catch { /* try again */ }
  }
  return false;
}

/** `wasDown`: whether the previous run ended with something down, so a long outage sends one message, not one per run. */
export async function check({ wasDown, notify, fetchImpl = fetch, pause = wait, targets = TARGETS }) {
  const results = await Promise.all(Object.entries(targets).map(async ([name, url]) => [name, await isUp(url, fetchImpl, pause)]));
  const down = results.filter(([, up]) => !up).map(([name]) => name);
  if (down.length && !wasDown) await notify(`Prep404: not answering: ${down.join(', ')}`);
  if (!down.length && wasDown) await notify('Prep404: everything is answering again');
  return down;
}

export async function telegram(text, { token, chatId, fetchImpl = fetch }) {
  if (!token || !chatId) return console.log(`phone alerts are not set up; would have sent: ${text}`);
  const res = await fetchImpl(`https://api.telegram.org/bot${token}/sendMessage`, { method: 'POST',
    headers: { 'content-type': 'application/json' }, body: JSON.stringify({ chat_id: chatId, text }), signal: AbortSignal.timeout(20_000) });
  if (!res.ok) throw new Error(`Telegram refused the message (HTTP ${res.status})`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { ALERT_TELEGRAM_BOT_TOKEN: token, ALERT_TELEGRAM_CHAT_ID: chatId, PREVIOUS } = process.env;
  const down = await check({ wasDown: PREVIOUS === 'failure', notify: (text) => telegram(text, { token, chatId }) });
  console.log(down.length ? `down: ${down.join(', ')}` : 'all answering');
  if (down.length) process.exitCode = 1;
}
