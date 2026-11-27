/**
 * Master Orchestrator for the Prep404 Question Pipeline
 *
 * Runs sequentially:
 *  1. 01_ingest_and_categorize.js   (Parse all 2,060 JSON datasets, repair legacy stems, classify 7 subjects & 26 topics)
 *  2. 02_deduplicate_questions.js   (Eliminate all duplicate stems/bilingual overlaps & remap 8 FK tables)
 *  3. 03_rebuild_exam_snapshots.js  (Standardize 350 exam titles/slugs & rebuild 356 exam_snapshots)
 *  4. 04_audit_question_bank.js     (Verify 0 duplicates & write question_pipeline/reports/latest_audit_report.json)
 */

const { execFileSync } = require('child_process');
const path = require('path');

const stages = [
  '01_ingest_and_categorize.js',
  '02_deduplicate_questions.js',
  '03_rebuild_exam_snapshots.js',
  '04_audit_question_bank.js',
];

for (const script of stages) {
  const fullPath = path.join(__dirname, script);
  console.log(`\n======================================================================`);
  console.log(`RUNNING STAGE: ${script}`);
  console.log(`======================================================================`);
  execFileSync(process.execPath, [fullPath], { stdio: 'inherit' });
}

console.log('\nALL 4 QUESTION PIPELINE STAGES COMPLETED SUCCESSFULLY.');
