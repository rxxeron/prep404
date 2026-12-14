// Subject-wise practice and learner insights: topic -> subject projection, weak spots, ready-to-run practice requests.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { randomUUID } from 'node:crypto';
import { PGlite } from '@electric-sql/pglite';
import { btree_gist } from '@electric-sql/pglite/contrib/btree_gist';
import { SignJWT, jwtVerify } from 'jose';
import { pgliteDb, type Db } from '../packages/platform/src/db.ts';
import { memoryKv } from '../packages/platform/src/kv.ts';
import { memoryBus, relayOnce } from '../packages/platform/src/events.ts';
import { toPrincipal, type Verifier } from '../packages/platform/src/http.ts';
import { createContent } from '../services/content/src/app.ts';
import { createAssessment } from '../services/assessment/src/app.ts';
import { createProgress } from '../services/progress/src/app.ts';

const secret = new TextEncoder().encode('test-secret-test-secret-test-secret!!');
const verify: Verifier = async (t) => toPrincipal((await jwtVerify(t, secret, { audience: 'authenticated' })).payload);
const token = (sub: string, role?: string) => new SignJWT({ app_metadata: role ? { prep404_staff_role: role } : {} })
  .setProtectedHeader({ alg: 'HS256' }).setSubject(sub).setAudience('authenticated').setExpirationTime('1h').sign(secret);
async function call(app: any, method: string, url: string, auth: string, body?: unknown) {
  const r = await app.inject({ method, url, payload: body as any, headers: { authorization: `Bearer ${auth}` } });
  return { status: r.statusCode, body: r.body ? JSON.parse(r.body) : null };
}
const SVC = ['content', 'assessment', 'progress'];
const dbs: Record<string, Db> = {}; const bus = memoryBus();
let content: any, assessment: any, progress: any, lead: string, me: string;
const ME = randomUUID();
async function pump() { for (let i = 0; i < 8; i++) { let n = 0; for (const s of SVC) n += await relayOnce(dbs[s], bus); n += await bus.drain(); if (!n) return; } }

before(async () => {
  const lite = new PGlite({ extensions: { btree_gist } });
  const dir = new URL('../db/migrations/', import.meta.url);
  for (const f of readdirSync(dir).sort()) await lite.exec(readFileSync(new URL(f, dir), 'utf8'));
  for (const s of SVC) dbs[s] = pgliteDb(lite, s);
  content = createContent({ db: dbs.content, verify });
  assessment = createAssessment({ db: dbs.assessment, kv: memoryKv(), bus, verify });
  progress = createProgress({ db: dbs.progress, bus, verify });
  [lead, me] = await Promise.all([token(randomUUID(), 'content_lead'), token(ME)]);
  await lite.exec(`INSERT INTO content.subjects (code, name) VALUES ('english', 'English'), ('math', 'Mathematics');
    INSERT INTO content.chapters (subject_id, code, name) VALUES (1, 'g', 'Grammar'), (2, 'a', 'Algebra');
    INSERT INTO content.topics (chapter_id, code, name) VALUES (1, 'prep', 'Prepositions'), (2, 'lin', 'Linear');`);
  for (let i = 0; i < 12; i++) {
    const topicId = i < 6 ? 1 : 2;
    const id = (await call(content.app, 'POST', '/api/v2/management/questions', lead, { stem: `Q${i}`, topicId, explanation: 'x',
      options: [1, 2, 3, 4].map((o) => ({ body: `Q${i}/${o}`, isCorrect: o === 1 })) })).body.id;
    await call(content.app, 'POST', `/api/v2/management/questions/${id}/review`, lead, { decision: 'approve', version: 1 });
  }
  await pump();
});

test('subject practice draws only from that subject; weak answers show up in insights with a plan', async () => {
  const s = await call(assessment.app, 'POST', '/api/v2/practice/sessions', me, { mode: 'subject', subjectCode: 'english', size: 6 });
  assert.equal(s.status, 201); assert.equal(s.body.items.length, 6);
  assert.ok(s.body.items.every((i: any) => i.topicId === 1));
  // all wrong in English
  const sub = await call(assessment.app, 'POST', `/api/v2/practice/sessions/${s.body.sessionId}/submit`, me,
    { answers: Array(6).fill(2), answerMs: Array(6).fill(5000) }); assert.equal(sub.status, 200, JSON.stringify(sub.body));
  const m = await call(assessment.app, 'POST', '/api/v2/practice/sessions', me, { mode: 'subject', subjectCode: 'math', size: 6 });
  await call(assessment.app, 'POST', `/api/v2/practice/sessions/${m.body.sessionId}/submit`, me, { answers: Array(6).fill(1), answerMs: Array(6).fill(5000) });
  await pump();

  const ins = (await call(progress.app, 'GET', '/api/v2/me/insights', me)).body;
  assert.deepEqual(ins.subjects.map((x: any) => [x.subjectCode, x.accuracy]), [['english', 0], ['math', 100]]);
  assert.equal(ins.weakTopics[0].topicId, 1);
  assert.equal(ins.strengths[0].topicId, 2);
  const kinds = ins.recommendations.map((r: any) => r.kind);
  assert.ok(kinds.includes('review_mistakes') && kinds.includes('practice_topic'));
  const topicPlan = ins.recommendations.find((r: any) => r.kind === 'practice_topic').practice;
  assert.equal((await call(assessment.app, 'POST', '/api/v2/practice/sessions', me, topicPlan)).status, 201, 'a recommendation runs as-is');
});

test('unknown subject gives a clear 409', async () => {
  assert.equal((await call(assessment.app, 'POST', '/api/v2/practice/sessions', me, { mode: 'subject', subjectCode: 'biology' })).status, 409);
});
