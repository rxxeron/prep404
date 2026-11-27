/**
 * Stage 4: Non-Destructive Question Bank & 8-University Structure Auditor
 *
 * Verifies:
 *  - Zero duplicate active question stems in `public.questions`
 *  - Zero broken option arrays (`jsonb_array_length(options) < 2`) on active MCQs
 *  - Subject & topic distribution across all 7 subjects and 26 topics
 *  - 8-University (`AIUB`, `AUST`, `BRACU`, `EWU`, `IUB`, `NSU`, `UAP`, `UIU`) Past Exams, Model Tests, Section Drills, and Unique MCQs
 *  - Active `exam_snapshots` parity with `public.exams`
 * Writes a timestamped JSON report to `question_pipeline/reports/latest_audit_report.json`.
 */

const fs = require('fs');
const path = require('path');
const { Pool } = require('../../archive/legacy_monorepo/server/node_modules/pg');
const dotenv = require('../../archive/legacy_monorepo/server/node_modules/dotenv');

dotenv.config({ path: path.resolve(__dirname, '../../archive/legacy_monorepo/server/.env') });

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DATABASE_URL && process.env.DATABASE_URL.includes('supabase.com')
    ? { rejectUnauthorized: false }
    : undefined,
  max: 5,
  connectionTimeoutMillis: 15000,
});

(async () => {
  const client = await pool.connect();
  try {
    console.log('=== PREP404 QUESTION PIPELINE HEALTH & STRUCTURE AUDIT ===');

    const healthRes = await client.query(`
      SELECT
        COUNT(*)::int AS total_questions,
        COUNT(*) FILTER (WHERE is_active = true)::int AS active_mcqs,
        COUNT(*) FILTER (WHERE is_active = false)::int AS isolated_non_mcqs,
        COUNT(DISTINCT lower(regexp_replace(trim(stem_primary), '\\s+', ' ', 'g'))) FILTER (WHERE is_active = true)::int AS distinct_active_stems,
        COUNT(*) FILTER (WHERE is_active = true AND jsonb_array_length(options) < 2)::int AS broken_option_sets,
        COUNT(*) FILTER (WHERE is_active = true AND language = 'bangla')::int AS active_bangla_mcqs,
        COUNT(*) FILTER (WHERE is_active = true AND language = 'english')::int AS active_english_mcqs
      FROM public.questions;
    `);
    const health = healthRes.rows[0];
    health.duplicate_active_mcqs = health.active_mcqs - health.distinct_active_stems;
    console.table([health]);

    const uniRes = await client.query(`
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
    console.log('\n=== 8-UNIVERSITY SUMMARY ===');
    console.table(uniRes.rows);

    const topicRes = await client.query(`
      SELECT
        s.slug AS subject_slug,
        t.slug AS topic_slug,
        COUNT(q.id) FILTER (WHERE q.is_active = true)::int AS active_mcqs
      FROM public.academic_topics t
      JOIN public.academic_subjects s ON s.id = t.subject_id
      LEFT JOIN public.questions q ON q.topic_id = t.id
      GROUP BY s.slug, t.slug
      ORDER BY s.slug, active_mcqs DESC;
    `);

    const examsRes = await client.query(`
      SELECT
        COALESCE(u.code, e.track) AS uni,
        e.exam_type,
        e.title,
        s.slug AS snapshot_slug,
        ROUND(e.duration_seconds / 60)::int AS duration_minutes,
        e.total_marks::numeric AS total_marks,
        COALESCE(e.negative_mark_per_question, 0)::numeric AS negative_mark,
        COUNT(eq.question_id)::int AS question_count
      FROM public.exams e
      LEFT JOIN public.universities u ON u.id = e.target_university_id
      LEFT JOIN public.exam_snapshots s ON s.exam_id = e.id
      LEFT JOIN public.exam_questions eq ON eq.exam_id = e.id
      WHERE e.is_active = true AND e.exam_type IN ('uni_exam', 'model_test')
      GROUP BY COALESCE(u.code, e.track), e.exam_type, e.title, s.slug, e.duration_seconds, e.total_marks, e.negative_mark_per_question
      ORDER BY COALESCE(u.code, e.track), e.exam_type DESC, e.title;
    `);

    const snapCountRes = await client.query(`
      SELECT exam_type, COUNT(*)::int AS snapshot_count
      FROM public.exam_snapshots
      GROUP BY exam_type
      ORDER BY exam_type;
    `);

    const report = {
      generated_at: new Date().toISOString(),
      question_bank_health: health,
      snapshot_counts_by_type: snapCountRes.rows,
      universities_summary: uniRes.rows,
      subject_topic_distribution: topicRes.rows,
      active_past_exams_and_model_tests: examsRes.rows,
    };

    const reportDir = path.resolve(__dirname, '../reports');
    fs.mkdirSync(reportDir, { recursive: true });
    const reportPath = path.join(reportDir, 'latest_audit_report.json');
    fs.writeFileSync(reportPath, JSON.stringify(report, null, 2), 'utf8');
    console.log(`\nSaved live audit report to: ${reportPath}`);
  } finally {
    client.release();
    await pool.end();
  }
})().catch(err => {
  console.error('FATAL ERROR:', err);
  process.exit(1);
});
