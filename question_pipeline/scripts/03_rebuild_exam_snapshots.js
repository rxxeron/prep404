/**
 * Properly Standardizes All Exam & Snapshot Names, Slugs, Tracks, and Pre-Materialized Payloads
 * in `public.exams` and `public.exam_snapshots`.
 */

const crypto = require('crypto');
const path = require('path');
const { Pool } = require('../../archive/legacy_monorepo/server/node_modules/pg');
const dotenv = require('../../archive/legacy_monorepo/server/node_modules/dotenv');

dotenv.config({ path: path.resolve(__dirname, '../../archive/legacy_monorepo/server/.env') });

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: { rejectUnauthorized: false },
});

function formatCleanExamTitle(rawTitle, uni, examType) {
  let t = String(rawTitle || '').trim();

  // 1. Fix double "IUB IUB"
  t = t.replace(/^IUB\s+IUB\s+/i, 'IUB ');

  // 2. Fix GENERAL Topic Mastery Drills
  const generalTopicFixes = {
    'Acids Bases Ph - Topic Mastery Drill': 'Chemistry Topic Drill â€” Acids, Bases & pH',
    'Blood Rbc Bilirubin - Topic Mastery Drill': 'Biology Topic Drill â€” Blood, RBC & Bilirubin',
    'Differentiation And Tangents - Topic Mastery Drill': 'Higher Math Topic Drill â€” Differentiation & Tangents',
    'Equations And Inequalities - Topic Mastery Drill': 'Mathematics Topic Drill â€” Equations & Inequalities',
    'Kinematics - Topic Mastery Drill': 'Physics Topic Drill â€” Kinematics & Motion',
    'Modal-Auxiliary-Verb - Topic Mastery Drill': 'English Topic Drill â€” Modal & Auxiliary Verbs',
    'Adjective - Topic Mastery Drill': 'English Topic Drill â€” Adjectives',
    'Adverb - Topic Mastery Drill': 'English Topic Drill â€” Adverbs',
    'Comparison of Adjective & Adverb - Topic Mastery Drill': 'English Topic Drill â€” Comparison of Adjectives & Adverbs',
    'Conjunction & Linkers - Topic Mastery Drill': 'English Topic Drill â€” Conjunctions & Linkers',
    'Contextual Vocabulary - Topic Mastery Drill': 'English Topic Drill â€” Contextual Vocabulary',
    'Gender - Topic Mastery Drill': 'English Topic Drill â€” Noun Gender',
    'Identification of Parts of Speech - Topic Mastery Drill': 'English Topic Drill â€” Identification of Parts of Speech',
    'Inference - Topic Mastery Drill': 'English Topic Drill â€” Reading Inference',
    'Interchange of Parts of Speech - Topic Mastery Drill': 'English Topic Drill â€” Interchange of Parts of Speech',
    'Inversion - Topic Mastery Drill': 'English Topic Drill â€” Sentence Inversion',
    'Noun - Topic Mastery Drill': 'English Topic Drill â€” Nouns',
    'Number - Topic Mastery Drill': 'English Topic Drill â€” Singular & Plural Number',
    'Pronoun - Topic Mastery Drill': 'English Topic Drill â€” Pronouns',
    'Sentence Structure - Topic Mastery Drill': 'English Topic Drill â€” Sentence Structure',
    'Verb - Topic Mastery Drill': 'English Topic Drill â€” Verbs & Tenses',
  };
  if (generalTopicFixes[t]) return generalTopicFixes[t];

  // 3. Standardize BRACU Model Tests & Section Exams
  t = t.replace(/^BRACU Admission Model Test (\d+)/i, 'BRACU Official Model Test $1');
  t = t.replace(/^BRACU Past Admission Test \(FALL 23 SLOT 0?(\d)\)/i, 'BRACU Past Exam (Fall 2023 Â· Slot $1)');
  t = t.replace(/^BRACU Past Admission Test \(SPRING 24 SLOT 0?(\d)\)/i, 'BRACU Past Exam (Spring 2024 Â· Slot $1)');
  t = t.replace(/^BRACU Admission Test \(SUMMER 2024 SLOT 0?(\d)\)/i, 'BRACU Past Exam (Summer 2024 Â· Slot $1)');
  t = t.replace(/^BRACU Admission Test \(FALL 2024\)/i, 'BRACU Past Exam (Fall 2024)');
  t = t.replace(/^BRACU Admission Test \(SPRING 2025\)/i, 'BRACU Past Exam (Spring 2025)');
  t = t.replace(/^BRACU Admission Test \(SUMMER 2025\)/i, 'BRACU Past Exam (Summer 2025)');

  // Add descriptive subject labels to bare BRACU Section A / C / D / E suffixes
  t = t.replace(/ - Section A$/i, ' â€” Section A: English Language');
  t = t.replace(/ - Section C$/i, ' â€” Section C: General Mathematics');
  t = t.replace(/ - Section D$/i, ' â€” Section D: Higher Math & Physics');
  t = t.replace(/ - Section E$/i, ' â€” Section E: Biology & Chemistry');
  t = t.replace(/ - Section A English Language$/i, ' â€” Section A: English Language');
  t = t.replace(/ - Section C Mathematics$/i, ' â€” Section C: General Mathematics');
  t = t.replace(/ - Section D Higher Mathematics And Physics$/i, ' â€” Section D: Higher Math & Physics');
  t = t.replace(/ - Section E Biology And Chemistry$/i, ' â€” Section E: Biology & Chemistry');

  // 4. Standardize AIUB Titles
  t = t.replace(/^AIUB BBA CIS Official Model Test$/i, 'AIUB BBA & CIS Official Model Test');
  t = t.replace(/^AIUB FST FE Official Model Test$/i, 'AIUB FST & FE Official Model Test');
  t = t.replace(/^AIUB BBA CIS Official Model Test - SAMPLE QUANTITATIVE SECTION$/i, 'AIUB BBA & CIS Model Test â€” Quantitative Math');
  t = t.replace(/^AIUB BBA CIS Official Model Test - SAMPLE VERBAL SECTION$/i, 'AIUB BBA & CIS Model Test â€” Verbal (English)');
  t = t.replace(/^AIUB FASS Official Model Test - Section C: VERBAL SECTION$/i, 'AIUB FASS Model Test â€” Section C: Verbal (English)');
  t = t.replace(/^AIUB FASS Official Model Test - Section D: QUANTITATIVE SECTION$/i, 'AIUB FASS Model Test â€” Section D: Quantitative Math');
  t = t.replace(/^AIUB FST FE Official Model Test - SECTION B: VERBAL SECTION$/i, 'AIUB FST & FE Model Test â€” Section B: Verbal (English)');
  t = t.replace(/^AIUB FST FE Official Model Test - SECTION C: QUANTITATIVE SECTION$/i, 'AIUB FST & FE Model Test â€” Section C: Quantitative Math');
  t = t.replace(/^AIUB FST Official Model Test - Section B: \(VERBAL SECTION\)$/i, 'AIUB FST Model Test â€” Section B: Verbal (English)');
  t = t.replace(/^AIUB FST Official Model Test - Section C: \(QUANTITATIVE SECTION\)$/i, 'AIUB FST Model Test â€” Section C: Quantitative Math');

  // 5. Standardize AUST Titles
  t = t.replace(/^AUST Engineering Rigorous HSC Model Test$/i, 'AUST Engineering Official Model Test');
  t = t.replace(/^AUST Admission Test \(FALL 2022\)/i, 'AUST Past Exam (Fall 2022)');
  t = t.replace(/^AUST Admission Test \(SPRING 2023\)/i, 'AUST Past Exam (Spring 2023)');

  // 6. Standardize EWU Titles
  t = t.replace(/^EWU Admission Test - Summer 2025 \(FBS\)/i, 'EWU Past Exam (Summer 2025 Â· FBS Business)');
  t = t.replace(/^EWU Admission Test - Summer 2025 \(FSE\)/i, 'EWU Past Exam (Summer 2025 Â· FSE Engineering)');

  // 7. Standardize IUB Titles
  t = t.replace(/^IUB Admission Test \(Summer 2025 Slot 2\)/i, 'IUB Past Exam (Summer 2025 Â· Slot 2)');
  t = t.replace(/^IUB Official Sample Model Test$/i, 'IUB Official Full Model Test');
  t = t.replace(/Basic Test: English - Section One \(Grammar\)/i, 'English Section 1: Grammar');
  t = t.replace(/Basic Test: English - Section Two \(Vocabulary\)/i, 'English Section 2: Vocabulary');
  t = t.replace(/Basic Test: English - Section Three \(Reading Comprehension\)/i, 'English Section 3: Reading Comprehension');
  t = t.replace(/Basic Test: General Math(ematics)?/i, 'General Mathematics');

  // 8. Standardize NSU Titles
  t = t.replace(/^Daily Live National Model Test #24 \(Private Varsity\)$/i, 'NSU Official Daily Live Model Test');
  t = t.replace(/^NSU SBE Business & Economics Admission Test$/i, 'NSU SBE (Business & Economics) Official Model Test');
  t = t.replace(/^NSU SEPS Engineering & Computing Admission Test$/i, 'NSU SEPS (Engineering & Computing) Official Model Test');
  t = t.replace(/^NSU Admission Test \(FALL 2023\)/i, 'NSU Past Exam (Fall 2023)');
  t = t.replace(/^NSU Admission Test \(SPRING 2024\)/i, 'NSU Past Exam (Spring 2024)');
  t = t.replace(/^NSU Admission Test \(SUMMER 2024\)/i, 'NSU Past Exam (Summer 2024)');
  t = t.replace(/^NSU Admission Test \(SPRING 2025\)/i, 'NSU Past Exam (Spring 2025)');
  t = t.replace(/^NSU Admission Test \(SUMMER 2025\)/i, 'NSU Past Exam (Summer 2025)');
  t = t.replace(/ - Section 1:? English Grammar And Vocabulary/i, ' â€” Section 1: English Grammar & Vocabulary');
  t = t.replace(/ - Section 1:? English$/i, ' â€” Section 1: English Grammar & Vocabulary');
  t = t.replace(/ - Section 2:? Quantitative( Aptitude)?$/i, ' â€” Section 2: Quantitative Aptitude');

  // 9. Standardize UAP & UIU Titles
  t = t.replace(/^UAP BBA Admission Model Test/i, 'UAP BBA Official Model Test');
  t = t.replace(/^UAP CSE Admission Model Test/i, 'UAP CSE Official Model Test');
  t = t.replace(/^UAP LAW AND HUMAN RIGHTS Admission Model Test/i, 'UAP Law & Human Rights Official Model Test');
  t = t.replace(/^UAP PHARMACY Admission Model Test/i, 'UAP Pharmacy Official Model Test');
  t = t.replace(/ - Part A Grammar GK IQ$/i, ' â€” Part A: Grammar, GK & IQ');
  t = t.replace(/^UIU ENGINEERING Official Model Test/i, 'UIU Engineering Official Model Test');
  t = t.replace(/^UIU PHARMACY Official Model Test/i, 'UIU Pharmacy Official Model Test');

  // Normalize separator " - " after parent exam name to " â€” "
  t = t.replace(/\s+-\s+/g, ' â€” ');
  return t;
}

function makeCleanSlug(title, usedSlugs) {
  let base = title
    .toLowerCase()
    .replace(/&/g, 'and')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  if (!base) base = 'exam';
  let candidate = base;
  let counter = 2;
  while (usedSlugs.has(candidate)) {
    candidate = `${base}-${counter++}`;
  }
  usedSlugs.add(candidate);
  return candidate;
}

(async () => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // 1. Delete snapshots for inactive or deleted exams
    const delRes = await client.query(`
      DELETE FROM public.exam_snapshots
      WHERE exam_id NOT IN (SELECT id FROM public.exams WHERE is_active = true);
    `);
    console.log(`Purged ${delRes.rowCount} stale exam_snapshots for inactive exams.`);

    // 2. Fetch all active exams
    const activeExams = await client.query(`
      SELECT
        e.id,
        e.title,
        e.track,
        e.exam_type,
        COALESCE(u.code, e.track, 'GENERAL') AS uni_code,
        ROUND(e.duration_seconds / 60)::int AS duration_minutes,
        e.total_marks,
        COALESCE(e.negative_mark_per_question, 0.0) AS negative_mark
      FROM public.exams e
      LEFT JOIN public.universities u ON u.id = e.target_university_id
      WHERE e.is_active = true
      ORDER BY COALESCE(u.code, e.track, 'GENERAL'), e.exam_type, e.title;
    `);

    const usedSlugs = new Set();
    let renamedExams = 0;
    let rebuiltSnapshots = 0;

    // Temporarily clear slugs to avoid unique constraint collision during clean rename
    await client.query(`DELETE FROM public.exam_snapshots;`);

    for (const ex of activeExams.rows) {
      const cleanUni = String(ex.uni_code || 'GENERAL').toUpperCase();
      const cleanTitle = formatCleanExamTitle(ex.title, cleanUni, ex.exam_type);
      const cleanSlug = makeCleanSlug(cleanTitle, usedSlugs);

      if (cleanTitle !== ex.title || cleanUni !== ex.track) {
        await client.query(
          `UPDATE public.exams SET title = $1, track = $2 WHERE id = $3::uuid;`,
          [cleanTitle, cleanUni, ex.id]
        );
        renamedExams++;
      }

      const qRes = await client.query(`
        SELECT
          q.id,
          q.stem_primary AS "questionText",
          q.options,
          q.solution_markdown AS explanation,
          s.name AS subject,
          t.name AS topic
        FROM public.exam_questions eq
        JOIN public.questions q ON q.id = eq.question_id
        LEFT JOIN public.academic_subjects s ON s.id = q.subject_id
        LEFT JOIN public.academic_topics t ON t.id = q.topic_id
        WHERE eq.exam_id = $1::uuid
        ORDER BY eq.question_order ASC;
      `, [ex.id]);

      if (qRes.rows.length === 0) continue;

      const durationMins = ex.duration_minutes || Math.max(15, qRes.rows.length);
      const totalMarks = Number(ex.total_marks) || qRes.rows.length;
      const negMark = Number(ex.negative_mark) || 0.0;
      const accessKey = `AK-${crypto.createHash('md5').update(String(ex.id)).digest('hex').slice(0, 10).toUpperCase()}`;

      const payloadJson = {
        id: ex.id,
        examId: ex.id,
        slug: cleanSlug,
        accessKey,
        title: cleanTitle,
        track: cleanUni,
        examType: ex.exam_type,
        durationMinutes: durationMins,
        totalMarks,
        negativeMark: negMark,
        questionCount: qRes.rows.length,
        questions: qRes.rows,
      };
      const payloadStr = JSON.stringify(payloadJson);
      const payloadHash = crypto.createHash('sha256').update(payloadStr).digest('hex');

      await client.query(`
        INSERT INTO public.exam_snapshots (
          exam_id, slug, access_key, title, exam_type, track,
          duration_minutes, total_marks, negative_mark, question_count,
          payload_json, payload_hash, version, created_at, updated_at
        ) VALUES (
          $1::uuid, $2, $3, $4, $5, $6,
          $7, $8, $9, $10,
          $11::jsonb, $12, 1, now(), now()
        );
      `, [
        ex.id,
        cleanSlug,
        accessKey,
        cleanTitle,
        ex.exam_type,
        cleanUni,
        durationMins,
        totalMarks,
        negMark,
        qRes.rows.length,
        payloadStr,
        payloadHash,
      ]);
      rebuiltSnapshots++;
    }

    await client.query('COMMIT');
    console.log(`Renamed ${renamedExams} exams and rebuilt ${rebuiltSnapshots} clean exam_snapshots.`);

    const sampleOut = await client.query(`
      SELECT slug, title, track, exam_type, question_count
      FROM public.exam_snapshots
      WHERE exam_type IN ('uni_exam', 'model_test')
      ORDER BY track, exam_type, title
      LIMIT 35;
    `);
    console.log('\n=== SAMPLE RENAMED SNAPSHOTS (uni_exam & model_test) ===');
    console.table(sampleOut.rows);

    const sampleSec = await client.query(`
      SELECT slug, title, track, question_count
      FROM public.exam_snapshots
      WHERE exam_type = 'section_exam'
      ORDER BY track, title
      LIMIT 25;
    `);
    console.log('\n=== SAMPLE RENAMED SNAPSHOTS (section_exam) ===');
    console.table(sampleSec.rows);
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('Snapshot rename failed:', err);
    process.exit(1);
  } finally {
    client.release();
    await pool.end();
  }
})();

