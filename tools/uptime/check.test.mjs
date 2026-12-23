import assert from 'node:assert/strict';
import test from 'node:test';
import { check, telegram } from './check.mjs';

const run = async (wasDown, failing, throws = false) => {
  const sent = []; let calls = 0;
  const down = await check({ wasDown, targets: { a: 'https://a', b: 'https://b' }, pause: async () => {}, notify: async (t) => sent.push(t),
    fetchImpl: async (url) => { calls++; if (url === failing) { if (throws) throw new Error('refused'); return { ok: false }; } return { ok: true }; } });
  return { down, sent, calls };
};

test('one message per outage, and one when it ends', async () => {
  assert.deepEqual((await run(false, null)).sent, []);
  const first = await run(false, 'https://b', true);
  assert.deepEqual([first.down, first.sent, first.calls], [['b'], ['Prep404: not answering: b'], 4], 'tried three times before alerting');
  assert.deepEqual((await run(true, 'https://b')).sent, []);
  assert.deepEqual((await run(true, null)).sent, ['Prep404: everything is answering again']);
});

test('a refused message is an error; missing settings are not', async () => {
  await telegram('x', {});
  await assert.rejects(telegram('x', { token: 't', chatId: '1', fetchImpl: async () => ({ ok: false, status: 401 }) }), /401/);
});
