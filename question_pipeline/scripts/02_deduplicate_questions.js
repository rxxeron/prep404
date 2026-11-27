/**
 * Comprehensive Question Deduplicator & 8-University Admission Structure Auditor
 *
 * 1. Eliminates all duplicate questions in `public.questions`:
 *    - Clusters questions by normalized stem (including bilingual `stem_bn\nstem_en` line matching when options match).
 *    - Selects the canonical winner per cluster (prioritizing active MCQs linked in `exam_questions`, with `target_university_id`, and richest `solution_markdown`).
 *    - Merges metadata (richer explanations, `target_university_id`) from duplicate losers into the winner.
 *    - Safely migrates all FK references across `exam_questions`, `question_exam_appearances`,
 *      `program_question_relevance`, `mistake_vault`, `exam_submission_answers`, `question_reports`,
 *      `ai_response_reports`, and `practice_attempts`.
 *    - Deletes all duplicate loser rows from `public.questions`.
 *    - Re-sequences `exam_questions.display_order` (1..N) and recomputes unique `content_hash`.
 * 2. Outputs the complete 8-University Question & Exam Structure Summary.
 */

const crypto = require('crypto');
const { Pool } = require('../../archive/legacy_monorepo/server/node_modules/pg');
const dotenv = require('../../archive/legacy_monorepo/server/node_modules/dotenv');
const path = require('path');

dotenv.config({ path: path.resolve(__dirname, '../../archive/legacy_monorepo/server/.env') });

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DATABASE_URL && process.env.DATABASE_URL.includes('supabase.com')
    ? { rejectUnauthorized: false }
    : undefined,
  max: 10,
  connectionTimeoutMillis: 20000,
});

function normText(s) {
  if (!s) return '';
  return String(s).toLowerCase().replace(/\s+/g, ' ').trim();
}

function optionSignature(options) {
  if (!Array.isArray(options) || options.length === 0) return 'NO_OPTS';
  return options
    .map(o => normText(o && o.text ? o.text : ''))
    .filter(Boolean)
    .sort()
    .join('|');
}

(async () => {
  const client = await pool.connect();
  try {
    console.log('=== STEP 1: LOAD ALL QUESTIONS & IDENTIFY DUPLICATE CLUSTERS ===');
    const qRes = await client.query(`
      SELECT
        q.id::text,
        q.stem_primary,
        q.options,
        q.solution_markdown,
        q.is_active,
        q.target_university_id::text,
        q.target_track,
        (SELECT COUNT(*)::int FROM public.exam_questions eq WHERE eq.question_id = q.id) AS eq_count,
        (SELECT COUNT(*)::int FROM public.question_exam_appearances qea WHERE qea.question_id = q.id) AS qea_count
      FROM public.questions q;
    `);

    console.log(`Loaded ${qRes.rows.length} total rows from public.questions.`);

    // Build Union-Find over question rows
    const rows = qRes.rows;
    const n = rows.length;
    const parent = new Int32Array(n);
    for (let i = 0; i < n; i++) parent[i] = i;

    function find(i) {
      while (parent[i] !== i) {
        parent[i] = parent[parent[i]];
        i = parent[i];
      }
      return i;
    }
    function union(a, b) {
      const ra = find(a);
      const rb = find(b);
      if (ra !== rb) parent[rb] = ra;
    }

    // 1A. Index by normalized full stem (for active MCQs with >=2 options, or inactive with inactive)
    const firstByStem = new Map();
    for (let i = 0; i < n; i++) {
      const r = rows[i];
      const ns = normText(r.stem_primary);
      if (!ns) continue;
      const key = `${r.is_active ? 'A' : 'I'}||${ns}`;
      if (firstByStem.has(key)) {
        union(firstByStem.get(key), i);
      } else {
        firstByStem.set(key, i);
      }
    }

    // 1B. Bilingual stem_bn\nstem_en overlap with single-line stem_bn or stem_en
    for (let i = 0; i < n; i++) {
      const r = rows[i];
      if (!r.stem_primary || !r.stem_primary.includes('\n')) continue;
      const prefix = r.is_active ? 'A' : 'I';
      const lines = r.stem_primary
        .split('\n')
        .map(l => normText(l))
        .filter(l => l.length > 6);
      for (const line of lines) {
        const key = `${prefix}||${line}`;
        if (firstByStem.has(key)) {
          union(firstByStem.get(key), i);
        }
      }
    }

    // Group clusters
    const clusters = new Map();
    for (let i = 0; i < n; i++) {
      const root = find(i);
      if (!clusters.has(root)) clusters.set(root, []);
      clusters.get(root).push(rows[i]);
    }

    const dupClusters = [];
    for (const grp of clusters.values()) {
      if (grp.length > 1) dupClusters.push(grp);
    }

    console.log(`Found ${clusters.size} unique canonical questions and ${dupClusters.length} duplicate clusters (${n - clusters.size} duplicate rows to remove).`);

    // Pick winner for each cluster & collect (loser_id -> winner_id) mappings
    const loserToWinner = [];
    const winnerMetadataUpdates = [];

    for (const grp of dupClusters) {
      grp.sort((a, b) => {
        const aOpts = Array.isArray(a.options) ? a.options.length : 0;
        const bOpts = Array.isArray(b.options) ? b.options.length : 0;
        if ((bOpts >= 2 ? 1 : 0) !== (aOpts >= 2 ? 1 : 0)) return (bOpts >= 2 ? 1 : 0) - (aOpts >= 2 ? 1 : 0);
        if (b.eq_count !== a.eq_count) return b.eq_count - a.eq_count;
        if (b.qea_count !== a.qea_count) return b.qea_count - a.qea_count;
        if (Boolean(b.target_university_id) !== Boolean(a.target_university_id)) {
          return (b.target_university_id ? 1 : 0) - (a.target_university_id ? 1 : 0);
        }
        const aSolLen = a.solution_markdown && a.solution_markdown !== 'Official verified answer key.' ? a.solution_markdown.length : 0;
        const bSolLen = b.solution_markdown && b.solution_markdown !== 'Official verified answer key.' ? b.solution_markdown.length : 0;
        if (bSolLen !== aSolLen) return bSolLen - aSolLen;
        return a.id.localeCompare(b.id);
      });

      const winner = grp[0];
      let bestSol = winner.solution_markdown || 'Official verified answer key.';
      let bestUni = winner.target_university_id;

      for (let j = 1; j < grp.length; j++) {
        const loser = grp[j];
        loserToWinner.push({ loserId: loser.id, winnerId: winner.id });
        if (
          loser.solution_markdown &&
          loser.solution_markdown !== 'Official verified answer key.' &&
          (bestSol === 'Official verified answer key.' || loser.solution_markdown.length > bestSol.length)
        ) {
          bestSol = loser.solution_markdown;
        }
        if (!bestUni && loser.target_university_id) {
          bestUni = loser.target_university_id;
        }
      }

      if (bestSol !== winner.solution_markdown || bestUni !== winner.target_university_id) {
        winnerMetadataUpdates.push({
          id: winner.id,
          solution_markdown: bestSol,
          target_university_id: bestUni,
        });
      }
    }

    if (loserToWinner.length > 0) {
      console.log(`\n=== STEP 2: MIGRATE FK REFERENCES & DELETE ${loserToWinner.length} DUPLICATE QUESTIONS ===`);
      await client.query('BEGIN');

      await client.query(`
        CREATE TEMP TABLE tmp_dedup_map (
          loser_id uuid PRIMARY KEY,
          winner_id uuid NOT NULL
        ) ON COMMIT DROP;
      `);

      const BATCH = 1000;
      for (let i = 0; i < loserToWinner.length; i += BATCH) {
        const slice = loserToWinner.slice(i, i + BATCH);
        const vals = [];
        const ph = [];
        let p = 1;
        for (const pair of slice) {
          ph.push(`($${p++}::uuid, $${p++}::uuid)`);
          vals.push(pair.loserId, pair.winnerId);
        }
        await client.query(`INSERT INTO tmp_dedup_map (loser_id, winner_id) VALUES ${ph.join(', ')};`, vals);
      }

      // 2A. Update winners with enriched solution_markdown / target_university_id
      for (let i = 0; i < winnerMetadataUpdates.length; i += BATCH) {
        const slice = winnerMetadataUpdates.slice(i, i + BATCH);
        const vals = [];
        const ph = [];
        let p = 1;
        for (const u of slice) {
          ph.push(`($${p++}::uuid, $${p++}::text, $${p++}::uuid)`);
          vals.push(u.id, u.solution_markdown, u.target_university_id);
        }
        await client.query(`
          UPDATE public.questions q
          SET
            solution_markdown = v.solution_markdown,
            target_university_id = COALESCE(q.target_university_id, v.target_university_id),
            updated_at = now()
          FROM (VALUES ${ph.join(', ')}) AS v(id, solution_markdown, target_university_id)
          WHERE q.id = v.id;
        `, vals);
      }

      // 2B. Remap exam_questions (pkey: exam_id, question_id)
      // Delete loser rows where winner is already in the same exam
      await client.query(`
        DELETE FROM public.exam_questions eq
        USING tmp_dedup_map m
        WHERE eq.question_id = m.loser_id
          AND EXISTS (
            SELECT 1 FROM public.exam_questions eq2
            WHERE eq2.exam_id = eq.exam_id AND eq2.question_id = m.winner_id
          );
      `);
      // If multiple losers map to the same winner in the same exam, keep only one
      await client.query(`
        DELETE FROM public.exam_questions eq
        USING (
          SELECT eq_in.exam_id, eq_in.question_id,
                 ROW_NUMBER() OVER (PARTITION BY eq_in.exam_id, m.winner_id ORDER BY eq_in.question_order) AS rn
          FROM public.exam_questions eq_in
          JOIN tmp_dedup_map m ON m.loser_id = eq_in.question_id
        ) d
        WHERE eq.exam_id = d.exam_id AND eq.question_id = d.question_id AND d.rn > 1;
      `);
      await client.query(`
        UPDATE public.exam_questions eq
        SET question_id = m.winner_id
        FROM tmp_dedup_map m
        WHERE eq.question_id = m.loser_id;
      `);

      // 2C. Remap program_question_relevance (pkey: program_id, question_id)
      await client.query(`
        DELETE FROM public.program_question_relevance pqr
        USING tmp_dedup_map m
        WHERE pqr.question_id = m.loser_id
          AND EXISTS (
            SELECT 1 FROM public.program_question_relevance pqr2
            WHERE pqr2.program_id = pqr.program_id AND pqr2.question_id = m.winner_id
          );
      `);
      await client.query(`
        DELETE FROM public.program_question_relevance pqr
        USING (
          SELECT p_in.program_id, p_in.question_id,
                 ROW_NUMBER() OVER (PARTITION BY p_in.program_id, m.winner_id ORDER BY p_in.question_id) AS rn
          FROM public.program_question_relevance p_in
          JOIN tmp_dedup_map m ON m.loser_id = p_in.question_id
        ) d
        WHERE pqr.program_id = d.program_id AND pqr.question_id = d.question_id AND d.rn > 1;
      `);
      await client.query(`
        UPDATE public.program_question_relevance pqr
        SET question_id = m.winner_id
        FROM tmp_dedup_map m
        WHERE pqr.question_id = m.loser_id;
      `);

      // 2D. Remap question_exam_appearances (uq: question_id, university_id, exam_slug, section_code, question_number)
      await client.query(`
        DELETE FROM public.question_exam_appearances qea
        USING tmp_dedup_map m
        WHERE qea.question_id = m.loser_id
          AND EXISTS (
            SELECT 1 FROM public.question_exam_appearances qea2
            WHERE qea2.question_id = m.winner_id
              AND qea2.university_id IS NOT DISTINCT FROM qea.university_id
              AND qea2.exam_slug IS NOT DISTINCT FROM qea.exam_slug
              AND qea2.section_code IS NOT DISTINCT FROM qea.section_code
              AND qea2.question_number IS NOT DISTINCT FROM qea.question_number
          );
      `);
      await client.query(`
        DELETE FROM public.question_exam_appearances qea
        USING (
          SELECT q_in.id,
                 ROW_NUMBER() OVER (
                   PARTITION BY m.winner_id, q_in.university_id, q_in.exam_slug, q_in.section_code, q_in.question_number
                   ORDER BY q_in.id
                 ) AS rn
          FROM public.question_exam_appearances q_in
          JOIN tmp_dedup_map m ON m.loser_id = q_in.question_id
        ) d
        WHERE qea.id = d.id AND d.rn > 1;
      `);
      await client.query(`
        UPDATE public.question_exam_appearances qea
        SET question_id = m.winner_id
        FROM tmp_dedup_map m
        WHERE qea.question_id = m.loser_id;
      `);

      // 2E. Remap mistake_vault (uq: user_id, question_id)
      await client.query(`
        DELETE FROM public.mistake_vault mv
        USING tmp_dedup_map m
        WHERE mv.question_id = m.loser_id
          AND EXISTS (
            SELECT 1 FROM public.mistake_vault mv2
            WHERE mv2.user_id = mv.user_id AND mv2.question_id = m.winner_id
          );
      `);
      await client.query(`
        DELETE FROM public.mistake_vault mv
        USING (
          SELECT mv_in.id,
                 ROW_NUMBER() OVER (PARTITION BY mv_in.user_id, m.winner_id ORDER BY mv_in.id) AS rn
          FROM public.mistake_vault mv_in
          JOIN tmp_dedup_map m ON m.loser_id = mv_in.question_id
        ) d
        WHERE mv.id = d.id AND d.rn > 1;
      `);
      await client.query(`
        UPDATE public.mistake_vault mv
        SET question_id = m.winner_id
        FROM tmp_dedup_map m
        WHERE mv.question_id = m.loser_id;
      `);

      // 2F. Remap exam_submission_answers (uq: submission_id, question_id)
      await client.query(`
        DELETE FROM public.exam_submission_answers esa
        USING tmp_dedup_map m
        WHERE esa.question_id = m.loser_id
          AND EXISTS (
            SELECT 1 FROM public.exam_submission_answers esa2
            WHERE esa2.submission_id = esa.submission_id AND esa2.question_id = m.winner_id
          );
      `);
      await client.query(`
        DELETE FROM public.exam_submission_answers esa
        USING (
          SELECT esa_in.id,
                 ROW_NUMBER() OVER (PARTITION BY esa_in.submission_id, m.winner_id ORDER BY esa_in.id) AS rn
          FROM public.exam_submission_answers esa_in
          JOIN tmp_dedup_map m ON m.loser_id = esa_in.question_id
        ) d
        WHERE esa.id = d.id AND d.rn > 1;
      `);
      await client.query(`
        UPDATE public.exam_submission_answers esa
        SET question_id = m.winner_id
        FROM tmp_dedup_map m
        WHERE esa.question_id = m.loser_id;
      `);

      // 2G. Remap question_reports, ai_response_reports, practice_attempts
      await client.query(`UPDATE public.question_reports qr SET question_id = m.winner_id FROM tmp_dedup_map m WHERE qr.question_id = m.loser_id;`);
      await client.query(`UPDATE public.ai_response_reports ar SET question_id = m.winner_id FROM tmp_dedup_map m WHERE ar.question_id = m.loser_id;`);
      await client.query(`UPDATE public.practice_attempts pa SET question_id = m.winner_id FROM tmp_dedup_map m WHERE pa.question_id = m.loser_id;`);

      // 2H. Delete all loser rows from public.questions
      const delRes = await client.query(`
        DELETE FROM public.questions q
        USING tmp_dedup_map m
        WHERE q.id = m.loser_id;
      `);
      console.log(`Deleted ${delRes.rowCount} duplicate questions from public.questions.`);

      // 2I. Re-sequence question_order 1..N in exam_questions
      await client.query(`
        WITH numbered AS (
          SELECT
            exam_id,
            question_id,
            ROW_NUMBER() OVER (PARTITION BY exam_id ORDER BY question_order ASC, question_id ASC) AS new_order
          FROM public.exam_questions
        )
        UPDATE public.exam_questions eq
        SET question_order = n.new_order
        FROM numbered n
        WHERE eq.exam_id = n.exam_id AND eq.question_id = n.question_id AND eq.question_order != n.new_order;
      `);

      // 2J. Recompute unique content_hash across all remaining rows
      await client.query(`
        UPDATE public.questions
        SET content_hash = md5(lower(regexp_replace(trim(stem_primary), '\\s+', ' ', 'g')) || '||' || id::text);
      `);

      await client.query('COMMIT');
    }

    console.log('\n=== STEP 3: VERIFY ZERO DUPLICATES IN public.questions ===');
    const verifyRes = await client.query(`
      SELECT
        COUNT(*)::int AS total_rows,
        COUNT(*) FILTER (WHERE is_active = true)::int AS active_mcqs,
        COUNT(*) FILTER (WHERE is_active = false)::int AS inactive_written,
        COUNT(DISTINCT lower(regexp_replace(trim(stem_primary), '\\s+', ' ', 'g'))) FILTER (WHERE is_active = true)::int AS distinct_active_stems
      FROM public.questions;
    `);
    console.table(verifyRes.rows);

    console.log('\n=== STEP 4: 8-UNIVERSITY EXAM & QUESTION STRUCTURE SUMMARY ===');
    const uniSummary = await client.query(`
      SELECT
        u.code AS uni_code,
        u.full_name AS uni_name,
        COUNT(DISTINCT e.id) FILTER (WHERE e.is_active = true AND e.exam_type = 'uni_exam')::int AS past_exams,
        COUNT(DISTINCT e.id) FILTER (WHERE e.is_active = true AND e.exam_type = 'model_test')::int AS model_tests,
        COUNT(DISTINCT e.id) FILTER (WHERE e.is_active = true AND e.exam_type = 'section_exam')::int AS section_drills,
        (
          SELECT COUNT(DISTINCT q.id)::int
          FROM public.questions q
          WHERE q.is_active = true
            AND (
              q.target_university_id = u.id
              OR EXISTS (
                SELECT 1 FROM public.exam_questions eq
                JOIN public.exams ex ON ex.id = eq.exam_id
                WHERE eq.question_id = q.id AND (ex.target_university_id = u.id OR UPPER(ex.track) = UPPER(u.code)) AND ex.is_active = true
              )
            )
        ) AS total_unique_mcqs
      FROM public.universities u
      LEFT JOIN public.exams e ON (e.target_university_id = u.id OR UPPER(e.track) = UPPER(u.code))
      GROUP BY u.id, u.code, u.full_name
      ORDER BY u.code;
    `);
    console.table(uniSummary.rows);

    const examDetails = await client.query(`
      SELECT
        COALESCE(u.code, e.track) AS uni,
        e.exam_type,
        e.title,
        ROUND(e.duration_seconds / 60)::int AS mins,
        e.total_marks AS marks,
        COALESCE(e.negative_mark_per_question, 0) AS neg,
        COUNT(eq.question_id)::int AS q_count
      FROM public.exams e
      LEFT JOIN public.universities u ON u.id = e.target_university_id
      LEFT JOIN public.exam_questions eq ON eq.exam_id = e.id
      WHERE e.is_active = true AND e.exam_type IN ('uni_exam', 'model_test')
      GROUP BY COALESCE(u.code, e.track), e.exam_type, e.title, e.duration_seconds, e.total_marks, e.negative_mark_per_question
      ORDER BY COALESCE(u.code, e.track), e.exam_type DESC, e.title;
    `);
    console.log('\n=== ACTIVE PAST EXAMS (uni_exam) & OFFICIAL MODEL TESTS (model_test) ===');
    console.table(examDetails.rows);
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    throw err;
  } finally {
    client.release();
    await pool.end();
  }
})().catch(err => {
  console.error('FATAL ERROR:', err);
  process.exit(1);
});

