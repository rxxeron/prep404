// Private-university bank (migration 0013): passages, question sets as printed, per-section rules, exam from a set.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { randomUUID } from 'node:crypto';
import { PGlite } from '@electric-sql/pglite';
import { btree_gist } from '@electric-sql/pglite/contrib/btree_gist';
import { SignJWT, jwtVerify } from 'jose';
import { pgliteDb } from '../packages/platform/src/db.ts';
import { toPrincipal, type Verifier } from '../packages/platform/src/http.ts';
import { createContent } from '../services/content/src/app.ts';

const secret = new TextEncoder().encode('test-secret-test-secret-test-secret!!');
const verify: Verifier = async (t) => toPrincipal((await jwtVerify(t, secret, { audience: 'authenticated' })).payload);
const token = (sub: string, role: string) => new SignJWT({ app_metadata: { prep404_staff_role: role } })
  .setProtectedHeader({ alg: 'HS256' }).setSubject(sub).setAudience('authenticated').setExpirationTime('1h').sign(secret);
const mcq = (stem: string, topicId: number) => ({ stem, topicId, explanation: 'x', options: [1, 2, 3, 4].map((o) => ({ body: `${stem}/${o}`, isCorrect: o === 2 })) });

let lite: PGlite; let content: any; let lead: string;
const STAFF = randomUUID();
const qs: string[] = [];
let passageId: string;

async function post(url: string, body: unknown) {
  const r = await content.app.inject({ method: 'POST', url, payload: body as any, headers: { authorization: `Bearer ${lead}` } });
  return JSON.parse(r.body);
}

before(async () => {
  lite = new PGlite({ extensions: { btree_gist } });
  const dir = new URL('../db/migrations/', import.meta.url);
  for (const f of readdirSync(dir).sort()) await lite.exec(readFileSync(new URL(f, dir), 'utf8'));
  content = createContent({ db: pgliteDb(lite, 'content'), verify });
  lead = await token(STAFF, 'content_lead');
  await lite.exec(`INSERT INTO content.subjects (code, name) VALUES ('english', 'English'), ('math', 'Mathematics');
    INSERT INTO content.chapters (subject_id, code, name) VALUES (1, 'cloze', 'Cloze'), (2, 'alg', 'Algebra');
    INSERT INTO content.topics (chapter_id, code, name) VALUES (1, 'cloze', 'Cloze test'), (2, 'lin', 'Linear equations');
    INSERT INTO content.exam_categories VALUES ('private_uni_mock', 'Private University Mock', 'catalog', true, 3, 40);
    INSERT INTO content.blueprints (code, name, updated_by) VALUES ('bracu-gen', 'BRACU general', '${STAFF}');
    INSERT INTO content.blueprint_sections (blueprint_code, position, subject_id, count, title, marks_per_correct, negative_mark, time_limit_sec)
      VALUES ('bracu-gen', 1, 1, 2, 'English Language', 1, 0, 1200), ('bracu-gen', 2, 2, 1, 'Mathematics', 2, 0.5, NULL);`);
  passageId = (await lite.query<{ id: string }>(`INSERT INTO content.passages (kind, instructions, body, word_box, subject_id, created_by)
    VALUES ('cloze', 'Fill in the blanks', 'Time and tide (1) ____ for none and (2) ____ ...', '{wait,failing,know}', 1, $1) RETURNING id`, [STAFF])).rows[0].id;
  for (const [stem, topic] of [['Blank 1', 1], ['Blank 2', 1], ['Solve 2x = 4', 2]] as const) qs.push((await post('/api/v2/management/questions', mcq(stem, topic))).id);
  await lite.query(`UPDATE content.questions SET passage_id = $1, passage_position = CASE id WHEN $2 THEN 1 ELSE 2 END WHERE id IN ($2, $3)`, [passageId, qs[0], qs[1]]);
});

async function makeSet(code: string) {
  const setId = (await lite.query<{ id: string }>(`INSERT INTO content.question_sets (code, title, institution_code, source_kind, exam_year, session, blueprint_code, created_by)
    VALUES ($1, 'BRACU Model Test 01', 'BRACU', 'model_test', 2025, 'summer', 'bracu-gen', $2) RETURNING id`, [code, STAFF])).rows[0].id;
  await lite.query(`INSERT INTO content.question_set_sections (set_id, position, code, title, subject_id)
    VALUES ($1, 1, 'english_language', 'Section A : English Language', 1), ($1, 2, 'mathematics', 'Section C : Mathematics', 2)`, [setId]);
  await lite.query(`INSERT INTO content.question_set_items (set_id, position, section_pos, question_id) VALUES ($1, 1, 1, $2), ($1, 2, 1, $3), ($1, 3, 2, $4)`, [setId, ...qs]);
  return setId;
}
const createExam = (setId: string, slug: string) =>
  lite.query<{ id: string }>(`SELECT content.create_exam_from_set($1, $2, 'private_uni_mock', 3600, $3) AS id`, [setId, slug, STAFF]);

test('a set with unapproved questions cannot become an exam', async () => {
  const setId = await makeSet('bracu-mt-01-draft');
  await assert.rejects(createExam(setId, 'bracu-mt-01-draft'), /not approved yet/);
});

test('an approved set becomes a draft exam with sections, rules and pinned versions', async () => {
  for (const id of qs) await post(`/api/v2/management/questions/${id}/review`, { decision: 'approve', version: 1 });
  const setId = await makeSet('bracu-mt-01');
  const examId = (await createExam(setId, 'bracu-mt-01')).rows[0].id;

  const exam = (await lite.query<any>(`SELECT title, status, institution_code, question_set_id FROM content.exams WHERE id = $1`, [examId])).rows[0];
  assert.deepEqual(exam, { title: 'BRACU Model Test 01', status: 'draft', institution_code: 'BRACU', question_set_id: setId });

  const sections = (await lite.query<any>(`SELECT position, code, marks_per_correct::float m, negative_mark::float n, time_limit_sec t
    FROM content.exam_sections WHERE exam_id = $1 ORDER BY position`, [examId])).rows;
  assert.deepEqual(sections, [
    { position: 1, code: 'english_language', m: 1, n: 0, t: 1200 },
    { position: 2, code: 'mathematics', m: 2, n: 0.5, t: null },
  ]);

  const items = (await lite.query<any>(`SELECT position, section_pos, question_id, version FROM content.exam_items WHERE exam_id = $1 ORDER BY position`, [examId])).rows;
  assert.deepEqual(items.map((i) => [i.position, i.section_pos, i.question_id, i.version]), [[1, 1, qs[0], 1], [2, 1, qs[1], 1], [3, 2, qs[2], 1]]);

  const cloze = (await lite.query<any>(`SELECT count(*)::int n FROM content.questions WHERE passage_id = $1`, [passageId])).rows[0];
  assert.equal(cloze.n, 2, 'both blanks share the passage');
});

test('drawing is a valid question kind; unknown kinds are not', async () => {
  await lite.query(`UPDATE content.questions SET kind = 'drawing' WHERE id = $1`, [qs[2]]);
  await assert.rejects(lite.query(`UPDATE content.questions SET kind = 'poem' WHERE id = $1`, [qs[2]]), /questions_kind_check/);
});

test('question-set API: build a model test, refuse until ready, then make the exam', async () => {
  const put = (body: unknown) => content.app.inject({ method: 'PUT', url: '/api/v2/management/question-sets/bracu-mt-02', payload: body as any, headers: { authorization: `Bearer ${lead}` } });
  const body = { title: 'BRACU Model Test 02', institutionCode: 'BRACU', sourceKind: 'model_test', examYear: 2025, blueprintCode: 'bracu-gen',
    sections: [{ code: 'english_language', title: 'Section A', subjectCode: 'english', questionIds: [qs[0], qs[1]] },
               { code: 'mathematics', title: 'Section C', subjectCode: 'math', questionIds: [qs[2]] }] };
  const r = await put(body);
  assert.equal(r.statusCode, 200); assert.equal(JSON.parse(r.body).questionCount, 3);
  const notReady = await post('/api/v2/management/question-sets/bracu-mt-02/exams', { slug: 'bracu-mt-02', categorySlug: 'private_uni_mock', durationSec: 3600 });
  assert.equal(notReady.error, 'set_not_ready');
  await put({ ...body, status: 'ready' });
  const made = await content.app.inject({ method: 'POST', url: '/api/v2/management/question-sets/bracu-mt-02/exams',
    payload: { slug: 'bracu-mt-02', categorySlug: 'private_uni_mock', durationSec: 3600 }, headers: { authorization: `Bearer ${lead}` } });
  assert.equal(made.statusCode, 201);
  const list = JSON.parse((await content.app.inject({ method: 'GET', url: '/api/v2/management/question-sets?institutionCode=BRACU', headers: { authorization: `Bearer ${lead}` } })).body);
  assert.ok(list.items.some((s: any) => s.code === 'bracu-mt-02' && s.approved_count === 3));
});
