// Runs the question-bank importer against DATABASE_URL (content schema).
//   node --import tsx services/content/src/import-bank-cli.ts --staff <uuid> [--bracu <structured_bracu dir>]
//        [--others <all_other_uni_questions.json>] [--approve] [--dry-run]
// --dry-run reads the files and runs the whole import inside a transaction that is rolled back, so it reports
// exactly what would change. --approve makes MCQs with one keyed answer live straight away (see import-bank.ts).
import { readFileSync } from 'node:fs';
import { pgDb } from '../../../packages/platform/src/db.ts';
import { loadBank, importBank } from './import-bank.ts';

const args = process.argv.slice(2);
const opt = (name: string) => { const i = args.indexOf(`--${name}`); return i >= 0 ? args[i + 1] : undefined; };
const flag = (name: string) => args.includes(`--${name}`);

const staffId = opt('staff');
if (!staffId || !/^[0-9a-f-]{36}$/i.test(staffId)) { console.error('--staff <uuid> is required (recorded as author / approver)'); process.exit(2); }
const bracuDir = opt('bracu'); const othersFile = opt('others');
if (!bracuDir && !othersFile) { console.error('give --bracu and/or --others'); process.exit(2); }
const url = process.env.DATABASE_URL;
if (!url) { console.error('DATABASE_URL is not set'); process.exit(2); }

const bank = loadBank({ bracuDir, othersFile });
console.log(`read ${bank.items.length} questions, ${bank.passages.length} passages, ${bank.papers.length} papers (${bank.skipped.length} skipped)`);

const db = pgDb({ url, schema: 'content', poolMax: 1, statementTimeoutMs: 60_000,
  ca: process.env.DATABASE_CA_FILE ? readFileSync(process.env.DATABASE_CA_FILE, 'utf8') : undefined });
const DRY = Symbol('dry-run');
let report: Awaited<ReturnType<typeof importBank>> | undefined;
try {
  await db.tx(async (t) => {
    // svc_content can't read identity, so --staff is taken as given: pass an active content_lead / super_admin id
    report = await importBank(t, bank, { staffId, approve: flag('approve') });
    if (flag('dry-run')) throw DRY;
  });
} catch (e) { if (e !== DRY) { console.error('import failed, nothing written:', (e as Error).message); await db.close(); process.exit(1); } }
await db.close();

const { skipped, ...counts } = report!;
console.log(flag('dry-run') ? 'DRY RUN (rolled back):' : 'imported:', JSON.stringify(counts, null, 2));
if (skipped.length) console.log(`skipped ${skipped.length}:`, skipped.slice(0, 20).map((s) => `${s.id} (${s.why})`).join('; '));
if (!flag('dry-run') && counts.approved) console.log('next: POST /api/v2/management/questions/republish (content_lead) until next is null, so practice picks up the approved questions');
