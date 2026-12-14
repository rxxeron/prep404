// Question-bank importer: reads the extracted papers' format, writes the content schema, re-runs without duplicating,
// and an approved import yields a ready set that becomes an exam.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync, mkdtempSync, mkdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { randomUUID } from 'node:crypto';
import { PGlite } from '@electric-sql/pglite';
import { btree_gist } from '@electric-sql/pglite/contrib/btree_gist';
import { pgliteDb } from '../packages/platform/src/db.ts';
import { loadBank, importBank, termOf, setCode } from '../services/content/src/import-bank.ts';

const STAFF = randomUUID();
const opt = (text: string, ok = false) => ({ id: randomUUID(), key_original: 'A', text, is_correct: ok });
const mcq = (id: string, stem: string, extra: object = {}) => ({ id, item_type: 'mcq_standalone', subject_slug: 'general_mathematics', topic_slug: 'algebra',
  subtopic_slug: 'linear_equations', stimulus_id: null, stem_primary: stem, options: [opt('1'), opt('2', true), opt('3'), opt('4')], solution_markdown: 'because', ...extra });
const ids = Array.from({ length: 8 }, () => randomUUID());
let dir: string; let othersFile: string;

before(() => {
  dir = mkdtempSync(join(tmpdir(), 'bank-'));
  for (const d of ['questions', 'stimuli', 'exams/model_tests', 'exams/past_papers']) mkdirSync(join(dir, d), { recursive: true });
  const prov = (slug: string, sec: string, n: number) => ({ provenance: [{ university_slug: 'bracu', exam_slug: slug, section_code: sec, question_number: n }] });
  writeFileSync(join(dir, 'questions/all_questions.json'), JSON.stringify([
    mcq(ids[0], 'Solve 2x = 4', prov('model_test_01', 'section_c', 21)),
    { ...mcq(ids[1], 'Select the most suitable word for blank (1):', prov('model_test_01', 'section_a', 1)), item_type: 'cloze_blank', subject_slug: 'english',
      topic_slug: 'cloze_test', subtopic_slug: 'contextual_vocabulary', stimulus_id: 'stim_cloze_X', blank_index: 1, context_snippet: 'Time and tide (1) ____ for none.' },
    { id: ids[2], item_type: 'written_essay', subject_slug: 'english', topic_slug: 'composition', subtopic_slug: 'argumentative_essay', stimulus_id: null,
      stem_primary: 'Write about an Eid morning.', written_rubric: { word_limit: 200 }, ...prov('model_test_01', 'section_b', 22) },
    mcq(ids[3], 'Solve 2x = 4', prov('BRACU_REAL_FALL_2024', 'section_c_mathematics', 5)),              // same question again in a past paper
    { ...mcq(ids[4], 'No key here', prov('BRACU_REAL_FALL_2024', 'section_c_mathematics', 6)), options: [opt('a'), opt('b')] },
  ]));
  writeFileSync(join(dir, 'stimuli/all_stimuli.json'), JSON.stringify([{ stimulus_id: 'stim_cloze_X', stimulus_type: 'cloze_passage', title: 'Cloze', content_text: 'Time and tide (1) ____ for none.' }]));
  writeFileSync(join(dir, 'exams/model_tests/model_test_01.json'), JSON.stringify({ exam_slug: 'model_test_01', exam_title: 'BRAC University Admission Model Test 01',
    is_model_test: true, sections: { section_a: [ids[1]], section_b: [ids[2]], section_c: [ids[0]] } }));
  writeFileSync(join(dir, 'exams/past_papers/fall.json'), JSON.stringify({ exam_slug: 'BRACU_REAL_FALL_2024', exam_title: 'BRAC University Admission Test - Fall 2024',
    is_model_test: false, sections: { section_c_mathematics: [ids[3], ids[4]] } }));
  othersFile = join(dir, 'others.json');
  writeFileSync(othersFile, JSON.stringify([mcq(ids[5], 'NSU: 3 + 4 = ?', { provenance: [{ university_code: 'NSU', exam_slug: 'nsu_spring_2024', exam_title: 'NSU Spring 2024',
    is_model_test: false, academic_term: 'Spring', academic_year: 2024, section_code: 'math', section_title: 'MATHEMATICS', question_number: 2 }] })]));
});

async function freshDb() {
  const lite = new PGlite({ extensions: { btree_gist } });
  const mig = new URL('../db/migrations/', import.meta.url);
  for (const f of readdirSync(mig).sort()) await lite.exec(readFileSync(new URL(f, mig), 'utf8'));
  return { lite, db: pgliteDb(lite, 'content') };
}

test('term and set-code parsing', () => {
  assert.deepEqual(termOf('BRACU_REAL_SUMMER_2024_SLOT_01'), { year: 2024, session: 'summer', slot: 1 });
  assert.deepEqual(termOf('past_exam_fall_23_slot_02'), { year: 2023, session: 'fall', slot: 2 });
  assert.deepEqual(termOf('model_test_10'), { year: null, session: null, slot: null });
  const long = setCode('EWU-east_west_university_admission_test___summer_2025__faculty_of_business_and_social_sciences___fbs_');
  assert.ok(long.length <= 63 && /^[a-z0-9][a-z0-9_-]+$/.test(long));
  assert.notEqual(long, setCode('EWU-east_west_university_admission_test___summer_2025__faculty_of_sciences_and_engineering___fse_'));
});

test('import for review: curriculum, passages, dedupe, sources and sets; re-run adds nothing', async () => {
  const { lite, db } = await freshDb();
  const bank = loadBank({ bracuDir: dir, othersFile });
  assert.equal(bank.papers.length, 3);
  const r1 = await db.tx((t) => importBank(t, bank, { staffId: STAFF }));
  assert.equal(r1.questionsNew, 5);                    // 6 items, one duplicate merged
  assert.equal(r1.duplicatesMerged, 1);
  assert.equal(r1.needsFix, 1);                        // the unkeyed MCQ stays a draft
  assert.equal(r1.approved, 0);
  assert.equal(r1.passages, 1);
  const q = (sql: string, p: unknown[] = []) => lite.query<any>(sql, p).then((r) => r.rows);
  assert.deepEqual((await q(`SELECT status, count(*)::int n FROM content.questions GROUP BY 1 ORDER BY 1`)).map((x) => `${x.status}:${x.n}`), ['draft:1', 'in_review:4']);
  const cloze = (await q(`SELECT stem, passage_id, passage_position FROM content.questions WHERE id = $1`, [ids[1]]))[0];
  assert.ok(cloze.stem.startsWith('Time and tide') && cloze.passage_id && cloze.passage_position === 1);
  assert.equal((await q(`SELECT kind FROM content.questions WHERE id = $1`, [ids[2]]))[0].kind, 'written');
  // the merged question carries both papers as sources
  assert.deepEqual((await q(`SELECT source_kind, exam_year, question_no FROM content.question_sources WHERE question_id = $1 ORDER BY exam_year`, [ids[0]]))
    .map((s) => `${s.source_kind}/${s.exam_year}/${s.question_no}`), ['model_test/0/21', 'past_paper/2024/5']);
  const sets = await q(`SELECT code, status, session, exam_year, (SELECT count(*)::int FROM content.question_set_items i WHERE i.set_id = s.id) n
    FROM content.question_sets s ORDER BY code`);
  assert.deepEqual(sets.map((s) => `${s.code}:${s.n}:${s.status}`), ['bracu-2024-fall:2:draft', 'bracu-mt-01:2:draft', 'nsu-nsu-spring-2024:1:draft']);
  // the essay is in the bank but not in the exam set (exams grade MCQs)
  assert.equal((await q(`SELECT count(*)::int n FROM content.question_set_sections ss JOIN content.question_sets s ON s.id = ss.set_id WHERE s.code = 'bracu-mt-01'`))[0].n, 2);
  assert.equal((await q(`SELECT ss.title FROM content.question_set_sections ss JOIN content.question_sets s ON s.id = ss.set_id WHERE s.code = 'bracu-mt-01' ORDER BY ss.position`))[0].title,
    'Section A: English Language');

  const r2 = await db.tx((t) => importBank(t, loadBank({ bracuDir: dir, othersFile }), { staffId: STAFF }));
  assert.equal(r2.questionsNew, 0); assert.equal(r2.questionsExisting, 5); assert.equal(r2.passages, 0); assert.equal(r2.subjects, 0);
  assert.equal((await q(`SELECT count(*)::int n FROM content.questions`))[0].n, 5);
  assert.equal((await q(`SELECT count(*)::int n FROM content.question_set_items`))[0].n, 5);
});

test('--approve: keyed MCQs go live, a fully keyed set is ready and becomes an exam', async () => {
  const { lite, db } = await freshDb();
  const r = await db.tx((t) => importBank(t, loadBank({ bracuDir: dir, othersFile }), { staffId: STAFF, approve: true }));
  assert.equal(r.approved, 3);
  const q = (sql: string, p: unknown[] = []) => lite.query<any>(sql, p).then((x) => x.rows);
  const v = (await q(`SELECT subject_code, correct_option FROM content.question_versions WHERE question_id = $1`, [ids[0]]))[0];
  assert.deepEqual(v, { subject_code: 'general_mathematics', correct_option: 2 });
  const sets = Object.fromEntries((await q(`SELECT code, status FROM content.question_sets`)).map((s) => [s.code, s.status]));
  assert.equal(sets['bracu-mt-01'], 'ready');
  assert.equal(sets['bracu-2024-fall'], 'draft');      // holds the unkeyed question
  await lite.exec(`INSERT INTO content.exam_categories VALUES ('private_uni_mock', 'Private University Mock', 'catalog', true, 3, 40)`);
  const setId = (await q(`SELECT id FROM content.question_sets WHERE code = 'bracu-mt-01'`))[0].id;
  const examId = (await q(`SELECT content.create_exam_from_set($1, 'bracu-mt-01-mock', 'private_uni_mock', 3600, $2) id`, [setId, STAFF]))[0].id;
  assert.equal((await q(`SELECT count(*)::int n FROM content.exam_items WHERE exam_id = $1`, [examId]))[0].n, 2);
});
