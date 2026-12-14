// Question-bank importer: loads extracted university papers (BRACU structured set + the other private universities)
// into the content schema — subjects/chapters/topics, passages, questions with options and sources, and one
// question set per printed paper. Safe to run again: questions keep their source ids, duplicates (same normalised
// stem + options) collapse into one question with several sources, and sets are rebuilt from the files.
//
// Nothing goes live by itself: questions land as 'in_review' for the review queue, unless `approve` is set, which
// approves only MCQs with exactly one keyed answer (after that, call POST /management/questions/republish so the
// practice bank picks them up). Written and drawing prompts are stored for reference; exams only take MCQs, so
// question sets list the MCQs of each paper.
import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import type { Queryable } from '../../../packages/platform/src/db.ts';

export type Kind = 'mcq' | 'written' | 'drawing';
export interface Item {
  id: string; kind: Kind; subject: string; chapter: string; topic: string;
  stem: string; explanation: string | null; options: { body: string; isCorrect: boolean }[];
  passageKey: string | null; passagePos: number | null;
}
export interface Passage { key: string; kind: 'cloze' | 'reading'; title: string | null; body: string; subject: string }
export interface Paper {
  code: string; title: string; institution: string; sourceKind: 'past_paper' | 'model_test';
  year: number | null; session: 'spring' | 'summer' | 'fall' | null;
  sections: { code: string; title: string; items: { id: string; no: number }[] }[];
}
export interface Bank { items: Item[]; passages: Passage[]; papers: Paper[]; skipped: { id: string; why: string }[] }

// ---------- reading the extracted files ----------
const SUBJECT_NAMES: Record<string, string> = {
  english: 'English', general_mathematics: 'General Mathematics', higher_mathematics: 'Higher Mathematics',
  physics: 'Physics', chemistry: 'Chemistry', biology: 'Biology', drawing: 'Drawing',
};
const BRACU_SECTIONS: Record<string, string> = {
  a: 'Section A: English Language', b: 'Section B: English Composition', c: 'Section C: General Mathematics',
  d: 'Section D: Higher Math & Physics', e: 'Section E: Biology & Chemistry', f: 'Section F: Drawing & Narration',
};
export const humanize = (s: string) => s.replace(/[_-]+/g, ' ').trim().replace(/\b\w/g, (c) => c.toUpperCase());
const slug = (s: string) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
const codeOf = (s: string) => s.toLowerCase().replace(/[^a-z0-9_]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 40) || 'general';
/** Set codes are ≤63 chars; long ones keep a short hash so two similar papers never share a code. */
export function setCode(raw: string): string {
  const s = slug(raw).replace(/^([a-z0-9]+)-\1-/, '$1-');   // 'ewu-ewu-fbs' → 'ewu-fbs'
  if (s.length <= 63) return s;
  return `${s.slice(0, 54).replace(/-+$/, '')}-${createHash('sha256').update(s).digest('hex').slice(0, 8)}`;
}
/** 'BRACU_REAL_FALL_2024', 'past_exam_spring_24_slot_01', 'nsu_summer_2025' → year + session. */
export function termOf(s: string): { year: number | null; session: Paper['session']; slot: number | null } {
  const t = s.toLowerCase();
  const session = (t.match(/spring|summer|fall/)?.[0] ?? null) as Paper['session'];
  const y4 = t.match(/(?:^|[^0-9])(19[7-9]\d|20\d\d)(?:[^0-9]|$)/)?.[1];
  const y2 = session ? t.match(new RegExp(`${session}[_ -]?(\\d{2})(?:[^0-9]|$)`))?.[1] : undefined;
  const slot = t.match(/slot[_ -]?0?(\d{1,2})/)?.[1];
  return { year: y4 ? +y4 : y2 ? 2000 + +y2 : null, session, slot: slot ? +slot : null };
}

function toItem(raw: any, skipped: Bank['skipped']): Item | null {
  const type: string = raw.item_type;
  const kind: Kind | null = type.startsWith('mcq') || type === 'cloze_blank' ? 'mcq' : type === 'written_essay' ? 'written' : type === 'drawing_prompt' ? 'drawing' : null;
  if (!kind) { skipped.push({ id: raw.id, why: `unknown item_type ${type}` }); return null; }
  let stem = String(raw.stem_primary ?? '').trim();
  if (!stem) { skipped.push({ id: raw.id, why: 'empty stem' }); return null; }
  // a cloze blank carries its sentence, so it still reads on its own in practice (the full passage is linked too)
  if (type === 'cloze_blank' && raw.context_snippet) stem = `${String(raw.context_snippet).trim()}\n\n${stem}`;
  const options = (raw.options ?? []).map((o: any) => ({ body: String(o.text ?? '').trim(), isCorrect: !!o.is_correct }));
  if (kind === 'mcq') {
    if (options.length < 2 || options.length > 6) { skipped.push({ id: raw.id, why: `${options.length} options` }); return null; }
    if (options.some((o: any) => !o.body)) { skipped.push({ id: raw.id, why: 'blank option' }); return null; }
  }
  const rubric = raw.written_rubric ?? {};
  const explanation = String(raw.solution_markdown ?? '').trim() || (kind !== 'mcq' && rubric.model_answer ? String(rubric.model_answer) : '') || null;
  return {
    id: raw.id, kind, subject: codeOf(raw.subject_slug ?? 'general'), chapter: codeOf(raw.topic_slug ?? 'general'),
    topic: codeOf(raw.subtopic_slug ?? raw.topic_slug ?? 'general'), stem, explanation,
    options: kind === 'mcq' ? options : [], passageKey: raw.stimulus_id ?? null,
    passagePos: Number.isInteger(raw.blank_index) && raw.blank_index >= 1 && raw.blank_index <= 50 ? raw.blank_index : null,
  };
}

/** structured_bracu/: questions/all_questions.json, stimuli/all_stimuli.json, exams/{model_tests,past_papers}/*.json */
export function loadBracu(dir: string, bank: Bank) {
  const raw: any[] = JSON.parse(readFileSync(join(dir, 'questions', 'all_questions.json'), 'utf8'));
  const byId = new Map<string, Item>();
  for (const r of raw) { const it = toItem(r, bank.skipped); if (it) { bank.items.push(it); byId.set(it.id, it); } }
  const stimuli: any[] = JSON.parse(readFileSync(join(dir, 'stimuli', 'all_stimuli.json'), 'utf8'));
  for (const s of stimuli) bank.passages.push({ key: s.stimulus_id, kind: s.stimulus_type === 'cloze_passage' ? 'cloze' : 'reading',
    title: s.title ?? null, body: String(s.content_text ?? '').trim(), subject: 'english' });
  // question numbers as printed, from each item's provenance
  const numberOf = new Map<string, number>();
  for (const r of raw) for (const p of r.provenance ?? []) if (p.question_number) numberOf.set(`${p.exam_slug}|${r.id}`, p.question_number);
  for (const kindDir of ['model_tests', 'past_papers']) {
    const d = join(dir, 'exams', kindDir); if (!existsSync(d)) continue;
    for (const f of readdirSync(d).filter((x) => x.endsWith('.json')).sort()) {
      const e = JSON.parse(readFileSync(join(d, f), 'utf8'));
      const isModel = kindDir === 'model_tests' || !!e.is_model_test;
      const mt = String(e.exam_title ?? '').match(/model test\s*0*(\d+)/i)?.[1];
      const term = termOf(e.exam_slug);
      const code = setCode(isModel && mt ? `bracu-mt-${mt.padStart(2, '0')}`
        : term.year && term.session ? `bracu-${term.year}-${term.session}${term.slot ? `-s${term.slot}` : ''}` : `bracu-${e.exam_slug}`);
      const sections = Object.entries<string[]>(e.sections ?? {}).map(([sc, ids]) => {
        const letter = sc.match(/^section_([a-f])(?:_|$)/)?.[1];
        return { code: codeOf(sc), title: letter ? BRACU_SECTIONS[letter] : humanize(sc),
          items: ids.filter((id) => byId.has(id)).map((id, i) => ({ id, no: numberOf.get(`${e.exam_slug}|${id}`) ?? i + 1 })) };
      });
      bank.papers.push({ code, title: e.exam_title ?? humanize(e.exam_slug), institution: 'BRACU', sourceKind: isModel ? 'model_test' : 'past_paper',
        year: term.year, session: term.session, sections });
    }
  }
}

/** all_other_uni_questions.json: each item names its paper and section in `provenance`. */
export function loadOthers(file: string, bank: Bank) {
  const raw: any[] = JSON.parse(readFileSync(file, 'utf8'));
  const papers = new Map<string, Paper>();
  for (const r of raw) {
    const it = toItem(r, bank.skipped); if (!it) continue;
    bank.items.push(it);
    for (const p of r.provenance ?? []) {
      const inst = String(p.university_code ?? p.university_slug ?? '').toUpperCase();
      const key = `${inst}|${p.exam_slug}`;
      let paper = papers.get(key);
      if (!paper) {
        const term = termOf(`${p.exam_slug} ${p.academic_term ?? ''} ${p.academic_year ?? ''}`);
        paper = { code: setCode(`${inst}-${p.exam_slug}`), title: p.exam_title ?? humanize(p.exam_slug), institution: inst,
          sourceKind: p.is_model_test ? 'model_test' : 'past_paper', year: p.academic_year ?? term.year, session: term.session, sections: [] };
        papers.set(key, paper);
      }
      const sc = codeOf(p.section_code ?? 'main');
      let sec = paper.sections.find((s) => s.code === sc);
      if (!sec) paper.sections.push(sec = { code: sc, title: p.section_title ? humanize(String(p.section_title).toLowerCase()) : humanize(sc), items: [] });
      sec.items.push({ id: it.id, no: p.question_number ?? sec.items.length + 1 });
    }
  }
  for (const p of papers.values()) { for (const s of p.sections) s.items.sort((a, b) => a.no - b.no); bank.papers.push(p); }
}

export function loadBank(paths: { bracuDir?: string; othersFile?: string }): Bank {
  const bank: Bank = { items: [], passages: [], papers: [], skipped: [] };
  if (paths.bracuDir) loadBracu(paths.bracuDir, bank);
  if (paths.othersFile) loadOthers(paths.othersFile, bank);
  return bank;
}

// ---------- writing to the content schema ----------
// same normalisation and hash as the content service, so the bank's dedupe index treats imported and authored alike
const normalise = (s: string) => s.normalize('NFKC').replace(/\s+/g, ' ').trim().toLowerCase();
export const contentHash = (stem: string, options: { body: string }[]) =>
  createHash('sha256').update(normalise(stem) + '\u0000' + options.map((o) => normalise(o.body)).join('\u0000')).digest();
const keyUuid = (key: string) => { const h = createHash('sha256').update(`passage:${key}`).digest('hex');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-5${h.slice(13, 16)}-${((parseInt(h[16], 16) & 3) | 8).toString(16)}${h.slice(17, 20)}-${h.slice(20, 32)}`; };

export interface ImportReport {
  subjects: number; topics: number; passages: number; questionsNew: number; questionsExisting: number; duplicatesMerged: number;
  approved: number; needsFix: number; sets: number; setItems: number; skipped: Bank['skipped'];
}

/** Writes the bank in one transaction (`t` must be inside it). `staffId` is recorded as author (and approver). */
export async function importBank(t: Queryable, bank: Bank, opts: { staffId: string; approve?: boolean }): Promise<ImportReport> {
  const rep: ImportReport = { subjects: 0, topics: 0, passages: 0, questionsNew: 0, questionsExisting: 0, duplicatesMerged: 0,
    approved: 0, needsFix: 0, sets: 0, setItems: 0, skipped: [...bank.skipped] };

  // curriculum: subject → chapter (topic_slug) → topic (subtopic_slug)
  const subjectId = new Map<string, number>(); const topicId = new Map<string, number>();
  for (const it of bank.items) {
    if (!subjectId.has(it.subject)) {
      const { rows: [s] } = await t.query<{ id: number; created: boolean }>(`INSERT INTO subjects (code, name) VALUES ($1, $2)
        ON CONFLICT (code) DO UPDATE SET code = EXCLUDED.code RETURNING id, (xmax = 0) AS created`, [it.subject, SUBJECT_NAMES[it.subject] ?? humanize(it.subject)]);
      subjectId.set(it.subject, s.id); if (s.created) rep.subjects++;
    }
    const tk = `${it.subject}|${it.chapter}|${it.topic}`;
    if (!topicId.has(tk)) {
      const { rows: [c] } = await t.query<{ id: number }>(`INSERT INTO chapters (subject_id, code, name) VALUES ($1, $2, $3)
        ON CONFLICT (subject_id, code) DO UPDATE SET code = EXCLUDED.code RETURNING id`, [subjectId.get(it.subject), it.chapter, humanize(it.chapter)]);
      const { rows: [tp] } = await t.query<{ id: number; created: boolean }>(`INSERT INTO topics (chapter_id, code, name) VALUES ($1, $2, $3)
        ON CONFLICT (chapter_id, code) DO UPDATE SET code = EXCLUDED.code RETURNING id, (xmax = 0) AS created`, [c.id, it.topic, humanize(it.topic)]);
      topicId.set(tk, tp.id); if (tp.created) rep.topics++;
    }
  }

  // passages: a stable id per source stimulus, so re-runs find the same row
  const passageId = new Map<string, string>();
  for (const p of bank.passages) {
    if (!p.body) continue;
    const id = keyUuid(p.key);
    const sid = subjectId.get(p.subject) ?? null;
    const { rows } = await t.query(`INSERT INTO passages (id, kind, title, body, subject_id, created_by) VALUES ($1, $2, $3, $4, $5, $6)
      ON CONFLICT (id) DO NOTHING RETURNING id`, [id, p.kind, p.title, p.body, sid, opts.staffId]);
    passageId.set(p.key, id); rep.passages += rows.length;
  }

  // questions: canonical id per content hash (first seen wins; an existing bank row wins over the files)
  const canonical = new Map<string, string>();       // source item id → question id used
  const seenHash = new Map<string, string>();
  for (const it of bank.items) {
    const hash = contentHash(it.stem, it.options);
    const hk = hash.toString('hex');
    const known = seenHash.get(hk);
    if (known) { canonical.set(it.id, known); rep.duplicatesMerged++; continue; }
    const { rows: [byId] } = await t.query<{ id: string }>(`SELECT id FROM questions WHERE id = $1`, [it.id]);
    const { rows: [byHash] } = byId ? { rows: [] as any[] } : await t.query<{ id: string }>(`SELECT id FROM questions WHERE content_hash = $1 AND status <> 'retired' LIMIT 1`, [hash]);
    if (byId || byHash) {
      const id = (byId ?? byHash).id; canonical.set(it.id, id); seenHash.set(hk, id); rep.questionsExisting++; continue;
    }
    const keyed = it.kind === 'mcq' && it.options.filter((o) => o.isCorrect).length === 1;
    const status = it.kind === 'mcq' && !keyed ? 'draft' : opts.approve && keyed ? 'approved' : 'in_review';
    if (status === 'draft') rep.needsFix++;
    const pid = it.passageKey ? passageId.get(it.passageKey) ?? null : null;
    await t.query(`INSERT INTO questions (id, kind, stem, explanation, topic_id, difficulty, status, passage_id, passage_position, content_hash, created_by)
      VALUES ($1, $2, $3, $4, $5, 'medium', $6, $7, $8, $9, $10)`,
      [it.id, it.kind, it.stem, it.explanation, topicId.get(`${it.subject}|${it.chapter}|${it.topic}`), status === 'approved' ? 'in_review' : status, pid, pid ? it.passagePos : null, hash, opts.staffId]);
    for (const [i, o] of it.options.entries())
      await t.query(`INSERT INTO question_options (question_id, position, body, is_correct) VALUES ($1, $2, $3, $4)`, [it.id, i + 1, o.body, o.isCorrect]);
    if (status === 'approved') {
      await t.query(`INSERT INTO question_versions (question_id, version, topic_id, subject_code, difficulty, passage_id, stem, options, correct_option, explanation, hints, approved_by)
        SELECT q.id, q.version, q.topic_id, $2, q.difficulty, q.passage_id, q.stem,
          (SELECT json_agg(json_build_object('pos', o.position, 'body', o.body) ORDER BY o.position) FROM question_options o WHERE o.question_id = q.id),
          (SELECT o.position FROM question_options o WHERE o.question_id = q.id AND o.is_correct), q.explanation, q.hints, $3
        FROM questions q WHERE q.id = $1`, [it.id, it.subject, opts.staffId]);
      // options first, then approved: the bank's trigger checks an approved MCQ has its key
      await t.query(`UPDATE questions SET status = 'approved', approved_version = version WHERE id = $1`, [it.id]);
      rep.approved++;
    }
    canonical.set(it.id, it.id); seenHash.set(hk, it.id); rep.questionsNew++;
  }

  // sources + question sets, one per paper
  const kindOf = new Map(bank.items.map((i) => [i.id, i.kind]));
  const subjectOf = new Map(bank.items.map((i) => [i.id, i.subject]));
  for (const paper of bank.papers) {
    for (const sec of paper.sections) for (const { id, no } of sec.items) {
      const qid = canonical.get(id); if (!qid) continue;
      await t.query(`INSERT INTO question_sources (question_id, institution_code, exam_year, book_ref, source_kind, session, question_no)
        VALUES ($1, $2, $3, $4, $5, $6, $7) ON CONFLICT DO NOTHING`,
        [qid, paper.institution, paper.year ?? 0, paper.title.slice(0, 200), paper.sourceKind, paper.session, no >= 1 && no <= 500 ? no : null]);
    }
    // exams grade MCQs, so a paper of essays / drawings only (kept in the bank with sources) gets no set
    if (!paper.sections.some((sec) => sec.items.some((x) => kindOf.get(x.id) === 'mcq' && canonical.has(x.id)))) continue;
    const { rows: [set] } = await t.query<{ id: string }>(`INSERT INTO question_sets (code, title, institution_code, source_kind, exam_year, session, created_by)
      VALUES ($1, $2, $3, $4, $5, $6, $7)
      ON CONFLICT (code) DO UPDATE SET title = EXCLUDED.title, exam_year = EXCLUDED.exam_year, session = EXCLUDED.session
      RETURNING id`, [paper.code, paper.title, paper.institution, paper.sourceKind, paper.year, paper.session, opts.staffId]);
    await t.query(`DELETE FROM question_set_items WHERE set_id = $1`, [set.id]);
    await t.query(`DELETE FROM question_set_sections WHERE set_id = $1`, [set.id]);
    let pos = 0; let secPos = 0;
    for (const sec of paper.sections) {
      const qids = [...new Set(sec.items.map((x) => canonical.get(x.id)).filter((q, i) => q && kindOf.get(sec.items[i].id) === 'mcq'))] as string[];
      if (!qids.length || secPos >= 12) continue;
      secPos++;
      const subjects = new Set(sec.items.map((x) => subjectOf.get(x.id)));
      const sid = subjects.size === 1 ? subjectId.get([...subjects][0]!) ?? null : null;
      await t.query(`INSERT INTO question_set_sections (set_id, position, code, title, subject_id) VALUES ($1, $2, $3, $4, $5)`, [set.id, secPos, sec.code, sec.title.slice(0, 200), sid]);
      for (const qid of qids) {
        const { rows } = await t.query(`INSERT INTO question_set_items (set_id, position, section_pos, question_id) VALUES ($1, $2, $3, $4)
          ON CONFLICT DO NOTHING RETURNING 1`, [set.id, pos + 1, secPos, qid]);
        if (rows.length) { pos++; rep.setItems++; }
      }
    }
    // a set is ready once every listed question is live
    await t.query(`UPDATE question_sets s SET status = CASE WHEN EXISTS (SELECT 1 FROM question_set_items i WHERE i.set_id = s.id)
        AND NOT EXISTS (SELECT 1 FROM question_set_items i JOIN questions q ON q.id = i.question_id WHERE i.set_id = s.id AND q.approved_version IS NULL)
        THEN 'ready' ELSE 'draft' END WHERE s.id = $1 AND s.status <> 'retired'`, [set.id]);
    rep.sets++;
  }
  return rep;
}
