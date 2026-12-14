// Private-university authoring: passages (cloze / reading / word box) and question sets (a model test or past paper as
// printed, section by section). A ready set becomes an exam in one call; daily tests come from schedule rules + blueprints.
import { z } from 'zod';
import type { FastifyInstance } from 'fastify';
import type { Db } from '../../../packages/platform/src/db.ts';
import { audit } from '../../../packages/platform/src/events.ts';
import { staff, notFound, AppError } from '../../../packages/platform/src/http.ts';

const AUTHORS = ['content_lead', 'question_setter'] as const;
const code = z.string().regex(/^[a-z0-9][a-z0-9_-]{1,62}$/);

const PassageIn = z.object({
  kind: z.enum(['cloze', 'reading', 'word_box', 'data_table', 'figure']),
  title: z.string().max(200).nullish(), instructions: z.string().max(2_000).nullish(),
  body: z.string().min(1).max(30_000), wordBox: z.array(z.string().trim().min(1).max(200)).max(40).default([]),
  subjectCode: z.string().max(40).nullish(),
});
const SetIn = z.object({
  title: z.string().min(2).max(200), institutionCode: z.string().regex(/^[A-Z0-9]{2,12}$/),
  sourceKind: z.enum(['past_paper', 'model_test', 'book', 'original']),
  examYear: z.number().int().min(1970).max(2100).nullish(), session: z.enum(['spring', 'summer', 'fall']).nullish(),
  edition: z.string().max(120).nullish(), blueprintCode: code.nullish(),
  status: z.enum(['draft', 'ready', 'retired']).default('draft'),
  sections: z.array(z.object({
    code: z.string().regex(/^[a-z0-9_]{1,40}$/), title: z.string().min(1).max(200), subjectCode: z.string().max(40).nullish(),
    questionIds: z.array(z.string().uuid()).min(1).max(200),
  })).min(1).max(12),
});
const FromSetIn = z.object({
  slug: z.string().regex(/^[a-z0-9-]{3,80}$/), categorySlug: z.string().regex(/^[a-z0-9_]{2,40}$/),
  durationSec: z.number().int().min(60).max(18_000), title: z.string().min(1).max(200).optional(),
});

export function questionSets(app: FastifyInstance, deps: { db: Db }) {
  const { db } = deps;
  const subjectId = async (t: { query: Db['query'] }, c?: string | null) => {
    if (!c) return null;
    const { rows: [s] } = await t.query<{ id: number }>(`SELECT id FROM subjects WHERE code = $1`, [c]);
    if (!s) throw new AppError(400, 'unknown_subject', `unknown subject: ${c}`);
    return s.id;
  };

  app.post('/api/v2/management/passages', async (req, reply) => {
    const me = staff(req, ...AUTHORS); const p = PassageIn.parse(req.body);
    const id = await db.tx(async (t) => {
      const { rows: [r] } = await t.query<{ id: string }>(`INSERT INTO passages (kind, title, instructions, body, word_box, subject_id, created_by)
        VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id`, [p.kind, p.title ?? null, p.instructions ?? null, p.body, p.wordBox, await subjectId(t, p.subjectCode), me.userId]);
      await audit(t, 'content', me.userId, 'passage.create', 'passage', r.id, { after: p });
      return r.id;
    });
    return reply.status(201).send({ id });
  });

  app.get('/api/v2/management/passages/:id', async (req) => {
    staff(req, ...AUTHORS, 'reviewer'); const { id } = z.object({ id: z.string().uuid() }).parse(req.params);
    const { rows: [p] } = await db.query<any>(`SELECT p.*, (SELECT coalesce(json_agg(json_build_object('id', q.id, 'position', q.passage_position, 'status', q.status)
        ORDER BY q.passage_position), '[]') FROM questions q WHERE q.passage_id = p.id) questions FROM passages p WHERE p.id = $1`, [id]);
    if (!p) throw notFound('passage');
    return p;
  });

  app.get('/api/v2/management/question-sets', async (req) => {
    staff(req, ...AUTHORS, 'reviewer', 'admin');
    const q = z.object({ institutionCode: z.string().optional(), sourceKind: z.string().optional() }).parse(req.query);
    const { rows } = await db.query<any>(`SELECT s.code, s.title, s.institution_code, s.source_kind, s.exam_year, s.session, s.edition, s.blueprint_code, s.status,
        (SELECT count(*)::int FROM question_set_items i WHERE i.set_id = s.id) question_count,
        (SELECT count(*)::int FROM question_set_items i JOIN questions qq ON qq.id = i.question_id WHERE i.set_id = s.id AND qq.approved_version IS NOT NULL) approved_count
      FROM question_sets s WHERE ($1::text IS NULL OR s.institution_code = $1) AND ($2::text IS NULL OR s.source_kind = $2)
      ORDER BY s.institution_code, s.exam_year DESC NULLS LAST, s.code`, [q.institutionCode ?? null, q.sourceKind ?? null]);
    return { items: rows };
  });

  // Create or replace a set; sections and their questions are replaced wholesale, numbered in the given order.
  app.put('/api/v2/management/question-sets/:code', async (req) => {
    const me = staff(req, 'content_lead'); const { code: c } = z.object({ code }).parse(req.params); const s = SetIn.parse(req.body);
    const all = s.sections.flatMap((x) => x.questionIds);
    if (new Set(all).size !== all.length) throw new AppError(400, 'duplicate_question', 'a question appears twice in the set');
    return db.tx(async (t) => {
      const { rows: found } = await t.query<{ id: string }>(`SELECT id FROM questions WHERE id = ANY($1::uuid[])`, [all]);
      if (found.length !== all.length) throw new AppError(400, 'unknown_question', 'some question ids do not exist');
      const { rows: [set] } = await t.query<{ id: string }>(`INSERT INTO question_sets (code, title, institution_code, source_kind, exam_year, session, edition, blueprint_code, status, created_by)
        VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)
        ON CONFLICT (code) DO UPDATE SET title = EXCLUDED.title, institution_code = EXCLUDED.institution_code, source_kind = EXCLUDED.source_kind,
          exam_year = EXCLUDED.exam_year, session = EXCLUDED.session, edition = EXCLUDED.edition, blueprint_code = EXCLUDED.blueprint_code, status = EXCLUDED.status
        RETURNING id`, [c, s.title, s.institutionCode, s.sourceKind, s.examYear ?? null, s.session ?? null, s.edition ?? null, s.blueprintCode ?? null, s.status, me.userId]);
      await t.query(`DELETE FROM question_set_items WHERE set_id = $1`, [set.id]);
      await t.query(`DELETE FROM question_set_sections WHERE set_id = $1`, [set.id]);
      let n = 0;
      for (const [i, x] of s.sections.entries()) {
        await t.query(`INSERT INTO question_set_sections (set_id, position, code, title, subject_id) VALUES ($1,$2,$3,$4,$5)`,
          [set.id, i + 1, x.code, x.title, await subjectId(t, x.subjectCode)]);
        for (const qid of x.questionIds)
          await t.query(`INSERT INTO question_set_items (set_id, position, section_pos, question_id) VALUES ($1,$2,$3,$4)`, [set.id, ++n, i + 1, qid]);
      }
      await audit(t, 'content', me.userId, 'question_set.upsert', 'question_set', c, { after: s });
      return { code: c, id: set.id, questionCount: n };
    });
  });

  // Model test / past paper → draft exam (sections, per-section rules, pinned versions). Publish it like any exam.
  app.post('/api/v2/management/question-sets/:code/exams', async (req, reply) => {
    const me = staff(req, 'content_lead', 'admin'); const { code: c } = z.object({ code }).parse(req.params); const b = FromSetIn.parse(req.body);
    return db.tx(async (t) => {
      const { rows: [set] } = await t.query<{ id: string; status: string }>(`SELECT id, status FROM question_sets WHERE code = $1`, [c]);
      if (!set) throw notFound('question set');
      if (set.status !== 'ready') throw new AppError(409, 'set_not_ready', 'mark the set ready before making an exam from it');
      try {
        const { rows: [r] } = await t.query<{ id: string }>(`SELECT create_exam_from_set($1, $2, $3, $4, $5, $6) AS id`,
          [set.id, b.slug, b.categorySlug, b.durationSec, me.userId, b.title ?? null]);
        await audit(t, 'content', me.userId, 'exam.create_from_set', 'exam', r.id, { after: { set: c, ...b } });
        return reply.status(201).send({ id: r.id, status: 'draft' });
      } catch (e: any) {
        if (/not approved yet/.test(e?.message)) throw new AppError(409, 'unapproved_questions', e.message);
        if (e?.code === '23505') throw new AppError(409, 'slug_taken', 'an exam with this slug exists');
        if (e?.code === '23503') throw new AppError(400, 'unknown_category', 'no such exam category');
        throw e;
      }
    });
  });
}
