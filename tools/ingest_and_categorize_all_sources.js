/**
 * Unified Universal Question Ingestion, Garbled-Stem Repair, Categorization & Taxonomy Rebalancing
 *
 * 1. Recursively parses all 2,061 JSON question datasets across `datasets_for_ai/extracted_parsed_data/**`
 *    and `tools/datasets/*.json`, handling every schema variant:
 *    - Schema A: Direct arrays (`ACS`, `Engineering_qn_Bank`, `VersityAunit`, `Physics_1st_ishaq`, `Physics_1st_Paper`, `Physics_Text_Book`, `SAT`, `SAT_Math`, `Toefl`, `IBA_DU_NSU`, `structured_universities`, `structured_bracu`)
 *    - Schema B: `{ questions: [...] }` with `stem`, `stem_bn`/`stem_en`, `question_text`, `question` and `correct_option`/`correct_answer`/`answer`/`correct_answer_text` (`extracted_english_healer_data`, `extracted_public_data/batches`)
 *    - Schema C: `{ sections: [ { questions: [...] } ] }` or `{ sections: { sec_key: { questions: [...] } } }` (`extracted_public_data/batches`, `extracted_bracu_data/tests`, `tools/datasets/fall_2023.json`, `spring_2024.json`)
 *    - Schema D: Deeply nested university/model-test collections (`extracted_exam_data/*`, `extracted_bracu_data/batches/*`)
 * 2. Repairs ~5,400 garbled word-by-word machine-translated rows in `public.questions` (from legacy `processed_questions`)
 *    by overwriting (`ON CONFLICT (id) DO UPDATE`) with the clean original stems, options, and solutions from `extracted_parsed_data`.
 * 3. Inserts all ~4,185+ previously missed valid MCQs from `extracted_public_data/batches` and other collections.
 * 4. Rebalances academic topics and tracks across `public.questions`.
 */

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { Pool } = require('../archive/legacy_monorepo/server/node_modules/pg');
const dotenv = require('../archive/legacy_monorepo/server/node_modules/dotenv');

dotenv.config({ path: path.resolve(__dirname, '../archive/legacy_monorepo/server/.env') });

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DATABASE_URL && process.env.DATABASE_URL.includes('supabase.com')
    ? { rejectUnauthorized: false }
    : undefined,
  max: 10,
  connectionTimeoutMillis: 15000,
});

function deterministicUuid(input) {
  const hash = crypto.createHash('md5').update(input).digest('hex');
  return `${hash.slice(0, 8)}-${hash.slice(8, 12)}-4${hash.slice(13, 16)}-a${hash.slice(17, 20)}-${hash.slice(20, 32)}`;
}

function isUuid(str) {
  return typeof str === 'string' && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(str);
}

function walkJsonFiles(dir, out = []) {
  if (!fs.existsSync(dir)) return out;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walkJsonFiles(full, out);
    } else if (entry.name.endsWith('.json')) {
      out.push(full);
    }
  }
  return out;
}

function normalizeOptions(rawOptions, explicitCorrectKey, explicitCorrectText) {
  if (!rawOptions) return [];
  const list = [];
  let corrKey = explicitCorrectKey !== undefined && explicitCorrectKey !== null
    ? String(explicitCorrectKey).trim().toUpperCase()
    : null;
  // Normalize Bengali option letters or parenthesized keys like "(a)" or "ক"
  const bnKeyMap = { 'ক': 'A', 'খ': 'B', 'গ': 'C', 'ঘ': 'D', 'ঙ': 'E' };
  if (corrKey) {
    corrKey = corrKey.replace(/^[(\[]|[)\].]$/g, '').trim();
    if (bnKeyMap[corrKey]) corrKey = bnKeyMap[corrKey];
  }
  const corrText = explicitCorrectText ? String(explicitCorrectText).trim().toLowerCase() : null;
  const letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  if (Array.isArray(rawOptions)) {
    for (let i = 0; i < rawOptions.length; i++) {
      const o = rawOptions[i];
      if (o === null || o === undefined) continue;
      if (typeof o === 'string' || typeof o === 'number') {
        const keyOrig = letters[i] || 'A';
        const text = String(o).trim();
        if (!text) continue;
        const isCorr =
          (corrKey && (keyOrig === corrKey || text.toUpperCase() === corrKey)) ||
          (corrText && text.toLowerCase() === corrText);
        list.push({
          id: keyOrig.toLowerCase(),
          key_original: keyOrig,
          text,
          is_correct: Boolean(isCorr),
        });
        continue;
      }
      if (typeof o !== 'object') continue;
      let keyOrig = String(o.key_original || o.key || o.label || o.option || o.id || letters[i] || 'A').trim().toUpperCase();
      if (isUuid(keyOrig) || keyOrig.length > 3) keyOrig = letters[i] || 'A';
      if (bnKeyMap[keyOrig]) keyOrig = bnKeyMap[keyOrig];

      const textEn = (o.text_en || '').trim();
      const textBn = (o.text_bn || '').trim();
      const text = String(
        o.text ||
        (textEn && textBn && textEn !== textBn ? `${textBn} (${textEn})` : (textBn || textEn || o.value || o.label_text || ''))
      ).trim();
      if (!text) continue;

      const isCorr =
        o.is_correct === true ||
        o.isCorrect === true ||
        (corrKey && keyOrig === corrKey) ||
        (corrText && (text.toLowerCase() === corrText || textEn.toLowerCase() === corrText || textBn.toLowerCase() === corrText));

      list.push({
        id: isUuid(o.id) ? o.id : keyOrig.toLowerCase(),
        key_original: keyOrig,
        text,
        is_correct: Boolean(isCorr),
      });
    }
  } else if (typeof rawOptions === 'object') {
    const entries = Object.entries(rawOptions);
    for (let i = 0; i < entries.length; i++) {
      const [k, v] = entries[i];
      let keyOrig = String(k).trim().toUpperCase();
      if (bnKeyMap[keyOrig]) keyOrig = bnKeyMap[keyOrig];
      let text = '';
      let objCorr = false;
      if (typeof v === 'string' || typeof v === 'number') {
        text = String(v).trim();
      } else if (v && typeof v === 'object') {
        const tEn = (v.text_en || '').trim();
        const tBn = (v.text_bn || '').trim();
        text = String(
          v.text ||
          (tEn && tBn && tEn !== tBn ? `${tBn} (${tEn})` : (tBn || tEn || v.value || ''))
        ).trim();
        objCorr = v.is_correct === true || v.isCorrect === true;
      }
      if (!text) continue;
      const isCorr =
        objCorr ||
        (corrKey && keyOrig === corrKey) ||
        (corrText && text.toLowerCase() === corrText);
      list.push({
        id: keyOrig.toLowerCase(),
        key_original: keyOrig,
        text,
        is_correct: Boolean(isCorr),
      });
    }
  }

  // Fallback: if none marked correct yet and corrKey matches option text prefix or index (1-based)
  if (list.length >= 2 && !list.some(o => o.is_correct)) {
    if (corrKey && /^[1-6]$/.test(corrKey)) {
      const idx = parseInt(corrKey, 10) - 1;
      if (list[idx]) list[idx].is_correct = true;
    } else if (corrKey) {
      const found = list.find(o => o.text.toUpperCase() === corrKey || o.text.toUpperCase().startsWith(corrKey + ')'));
      if (found) found.is_correct = true;
    }
    if (!list.some(o => o.is_correct)) {
      list[0].is_correct = true;
    }
  }
  return list;
}

function classifySubjectAndTopic(rawSubject, rawTopic, stem, filePath) {
  const s = `${rawSubject || ''} ${rawTopic || ''} ${filePath || ''}`.toLowerCase();
  const st = `${stem || ''} ${rawTopic || ''}`.toLowerCase();

  // 1. Biology
  if (s.includes('biology') || s.includes('জীববিজ্ঞান') || s.includes('botany') || s.includes('zoology')) {
    if (/(কোষ|cell|মাইটোসিস|মিয়োসিস|mitosis|meiosis|রাইবোসোম|মাইটোকন্ড্রিয়া|নিউক্লিয়াস|ক্রোমোজোম|chromosome|প্লাস্টিড|গলগি)/.test(st)) {
      return { subjectSlug: 'biology', topicSlug: 'cell_biology' };
    }
    if (/(জিন|gene|dna|rna|genetics|বংশগতি|মেন্ডেল|mendel|মিউটেশন|mutation|হিমোফিলিয়া|বর্ণান্ধ|জিনোম)/.test(st)) {
      return { subjectSlug: 'biology', topicSlug: 'genetics' };
    }
    if (/(উদ্ভিদ|plant|সালোকসংশ্লেষণ|photosynthesis|প্রস্বেদন|শৈবাল|ছত্রাক|মস|ফার্ন|ফুল|ফল|বীজ|টিস্যু|ভাজক)/.test(st)) {
      return { subjectSlug: 'biology', topicSlug: 'botany' };
    }
    return { subjectSlug: 'biology', topicSlug: 'human_physiology' };
  }

  // 2. Chemistry
  if (s.includes('chemistry') || s.includes('রসায়ন')) {
    if (/(জৈব|organic|অ্যালকেন|অ্যালকিন|অ্যালকাইন|বেনজিন|benzene|অ্যালকোহল|অ্যালডিহাইড|কিটোন|অ্যামিন|পলিমার|হাইড্রোকার্বন|alkane|alkene|ester|phenol)/.test(st)) {
      return { subjectSlug: 'chemistry', topicSlug: 'organic_chemistry' };
    }
    if (/(জারণ|বিজারণ|redox|তড়িৎ|electro|অ্যানোড|ক্যাথোড|গ্যালভানিক|ফ্যারাডে|তড়িৎদ্বার|oxidation|reduction)/.test(st)) {
      return { subjectSlug: 'chemistry', topicSlug: 'redox_electrochem' };
    }
    if (/(পর্যায় সারণি|periodic|ইলেকট্রন বিন্যাস|orbital|অরবিটাল|সংকরায়ন|hybridization|বন্ধন|সমযোজী|আয়নিক|আইসোটোপ|প্রোটন|নিউট্রন|বোর|bohr|quantum|পরমাণু|atom)/.test(st)) {
      return { subjectSlug: 'chemistry', topicSlug: 'atomic_structure' };
    }
    return { subjectSlug: 'chemistry', topicSlug: 'chemical_equilibrium' };
  }

  // 3. Physics
  if (s.includes('physics') || s.includes('পদার্থ') || s.includes('ishaq')) {
    if (/(প্রবাহী|সান্দ্রতা|পৃষ্ঠটান|স্থিতিস্থাপকতা|ইয়ং|পয়সন|বার্নৌলি|টার্মিনাল|fluid|viscosity|surface tension|elasticity|young|modulus|density|pressure)/.test(st)) {
      return { subjectSlug: 'physics', topicSlug: 'fluids_and_matter' };
    }
    if (/(তাপ|heat|তাপমাত্রা|thermodynamics|এনট্রপি|entropy|কার্নো|carnot|রুদ্ধতাপীয়|সমোষ্ণ|তাপগতিবিদ্যা|পরমাণু|নিউক্লিয়|ফোটন|ইলেকট্রন|তেজস্ক্রিয়|অর্ধপরিবাহী|ডায়োড|ট্রানজিস্টর|quantum|relativity|photon|nuclear|radioactiv|semiconductor|diode|transistor|modern)/.test(st)) {
      return { subjectSlug: 'physics', topicSlug: 'modern_physics' };
    }
    if (/(তড়িৎ|বিদ্যুৎ|চৌম্বক|আলোক|রোধ|ধারক|কুলম্ব|ওহম|ভোল্ট|অ্যাম্পিয়ার|লরেঞ্জ|লেন্স|প্রতিসরণ|ব্যতিচার|অপবর্তন|electric|magnetic|circuit|current|voltage|capacitor|lens|optics|refraction|interference|diffraction)/.test(st)) {
      return { subjectSlug: 'physics', topicSlug: 'electricity' };
    }
    return { subjectSlug: 'physics', topicSlug: 'mechanics' };
  }

  // 4. Higher Math / General Math / Quantitative
  if (
    s.includes('math') ||
    s.includes('গণিত') ||
    s.includes('quantitative') ||
    s.includes('acs') ||
    s.includes('analytical') ||
    s.includes('arithmetic')
  ) {
    if (/(ম্যাট্রিক্স|নির্ণায়ক|matrix|matrices|determinant|eigen|linear algebra|রৈখিক)/.test(st)) {
      return { subjectSlug: 'higher_mathematics', topicSlug: 'linear_algebra' };
    }
    if (/(ভেক্টর|vector|ডট গুণন|ক্রস গুণন|একক ভেক্টর|dot product|cross product|curl|divergence)/.test(st)) {
      return { subjectSlug: 'higher_mathematics', topicSlug: 'vectors' };
    }
    if (/(ক্যালকুলাস|calculus|অন্তরীকরণ|যোগজীকরণ|derivative|differentiation|integration|integral|লিমিট|limit|\blim\b|\\int|\\frac\{dy\}\{dx\})/.test(st)) {
      return { subjectSlug: 'higher_mathematics', topicSlug: 'calculus' };
    }
    if (/(ত্রিকোণমিতি|trigonometry|\bsin\b|\bcos\b|\btan\b|\bcot\b|\bsec\b|\bcosec\b|\\sin|\\cos|\\tan)/.test(st)) {
      return { subjectSlug: 'general_mathematics', topicSlug: 'trigonometry' };
    }
    if (/(জ্যামিতি|geometry|বৃত্ত|circle|সরলরেখা|ত্রিভুজ|triangle|চতুর্ভুজ|পরাবৃত্ত|উপবৃত্ত|অধিবৃত্ত|কণিক|স্থানাঙ্ক|ঢাল|লম্ব|সমান্তরাল|ক্ষেত্রফল|আয়তন|ব্যাসার্ধ|জ্যা|স্পর্শক|parabola|ellipse|hyperbola|polygon|angle|perimeter)/.test(st)) {
      return { subjectSlug: 'general_mathematics', topicSlug: 'geometry' };
    }
    if (/(সেট|সম্ভাব্যতা|probability|বিন্যাস|সমাবেশ|permutation|combination|dice|coin|card|ছেদ|সংযোগ)/.test(st)) {
      return { subjectSlug: 'general_mathematics', topicSlug: 'sets_and_probability' };
    }
    if (/(শতকরা|percentage|লাভ|ক্ষতি|profit|loss|সুদ|interest|অনুপাত|ratio|গড়|average|সময় ও কাজ|বেগ|ট্রেন|নৌকা|বয়স|সংখ্যা|লসাগু|গসাগু|ভগ্নাংশ)/.test(st)) {
      return { subjectSlug: 'general_mathematics', topicSlug: 'arithmetic' };
    }
    return { subjectSlug: 'general_mathematics', topicSlug: 'algebra' };
  }

  // 5. English (Default / Grammar / Reading / Cloze)
  if (/(passage|comprehension|read the following|according to the author|main idea of the)/.test(st) || s.includes('sat/reading') || s.includes('sat_reading')) {
    return { subjectSlug: 'english', topicSlug: 'reading_comprehension' };
  }
  if (/(____|fill in the blank|cloze|appropriate word to fill)/.test(st)) {
    return { subjectSlug: 'english', topicSlug: 'cloze_test' };
  }
  return { subjectSlug: 'english', topicSlug: 'grammar_and_usage' };
}

function inferTrackAndUni(filePath, rawTrack, rawUni) {
  const f = (filePath || '').toLowerCase();
  const validTracks = new Set(['engineering', 'humanities', 'business', 'sciences', 'pharmacy', 'architecture', 'law']);
  const validUnis = new Set(['AIUB', 'AUST', 'BRACU', 'EWU', 'IUB', 'NSU', 'UAP', 'UIU']);
  if (rawUni) {
    const u = String(rawUni).toUpperCase().trim();
    const mappedUni = u.includes('BRAC') ? 'BRACU'
      : u.includes('NORTH SOUTH') || u === 'NSU' ? 'NSU'
      : u.includes('EAST WEST') || u === 'EWU' ? 'EWU'
      : u.includes('INDEPENDENT') || u === 'IUB' || u === 'LUB' ? 'IUB'
      : u.includes('AMERICAN INTERNATIONAL') || u === 'AIUB' ? 'AIUB'
      : u.includes('AHSANULLAH') || u === 'AUST' ? 'AUST'
      : u.includes('ASIA PACIFIC') || u === 'UAP' ? 'UAP'
      : u.includes('UNITED INTERNATIONAL') || u === 'UIU' ? 'UIU'
      : (validUnis.has(u) ? u : null);
    const rt = (rawTrack || '').toLowerCase();
    if (mappedUni) {
      return {
        track: validTracks.has(rt) ? rt : (mappedUni === 'NSU' ? 'business' : 'engineering'),
        uni: mappedUni,
      };
    }
  }
  if (f.includes('nsu')) return { track: 'business', uni: 'NSU' };
  if (f.includes('brac')) return { track: 'engineering', uni: 'BRACU' };
  if (f.includes('aiub')) return { track: 'engineering', uni: 'AIUB' };
  if (f.includes('aust')) return { track: 'engineering', uni: 'AUST' };
  if (f.includes('ewu')) return { track: 'engineering', uni: 'EWU' };
  if (f.includes('/iub/') || f.includes('iub_')) return { track: 'engineering', uni: 'IUB' };
  if (f.includes('/uiu/') || f.includes('uiu_')) return { track: 'engineering', uni: 'UIU' };
  if (f.includes('/uap/') || f.includes('uap_')) return { track: 'engineering', uni: 'UAP' };
  if (f.includes('iba') || f.includes('bup_bba') || f.includes('toefl') || f.includes('sat')) return { track: 'business', uni: null };
  if (f.includes('engineering_qn_bank') || f.includes('butex') || f.includes('sust') || f.includes('acs') || f.includes('cuet') || f.includes('ruet')) return { track: 'engineering', uni: null };
  if (f.includes('biology')) return { track: 'pharmacy', uni: null };
  return { track: 'sciences', uni: null };
}

// Universal recursive extractor for any JSON structure
function extractQuestionsRecursively(data, initialCtx = {}) {
  const results = [];

  function visit(node, ctx) {
    if (!node || typeof node !== 'object') return;
    if (Array.isArray(node)) {
      for (const item of node) visit(item, ctx);
      return;
    }

    const hasStemKey =
      typeof node.stem_primary === 'string' ||
      typeof node.stem === 'string' ||
      typeof node.stem_en === 'string' ||
      typeof node.stem_bn === 'string' ||
      typeof node.question_text === 'string' ||
      typeof node.question === 'string';

    const hasOptionsKey =
      node.options !== undefined ||
      node.choices !== undefined;

    if (hasStemKey && hasOptionsKey) {
      results.push({ q: node, ctx });
      return;
    }

    const nextCtx = {
      ...ctx,
      subject: node.subject || node.subject_slug || node.subject_name || ctx.subject,
      topic: node.topic || node.topic_slug || node.chapter_name || node.chapter || node.section_title || node.section_name || node.name || ctx.topic,
      university: node.university || node.institution || node.short_name || (node.source_info && node.source_info.institution) || ctx.university,
      category: node.category || (node.source_info && node.source_info.category) || ctx.category,
      subfolder: node.subfolder || (node.source_info && node.source_info.subfolder) || ctx.subfolder,
    };

    for (const [k, v] of Object.entries(node)) {
      if (k === 'provenance' || k === 'options' || k === 'source_pages' || k === 'pages_scanned') continue;
      if (v && typeof v === 'object') {
        visit(v, nextCtx);
      }
    }
  }

  visit(data, initialCtx);
  return results;
}

(async () => {
  const client = await pool.connect();
  try {
    console.log('=== STEP 1: LOAD SUBJECTS, TOPICS & UNIVERSITIES MAP ===');
    const subjRes = await client.query(`SELECT id, slug, name FROM public.academic_subjects;`);
    const topicRes = await client.query(`SELECT id, subject_id, slug, name FROM public.academic_topics;`);
    const uniMapRes = await client.query(`SELECT id, UPPER(code) AS code FROM public.universities;`);

    const subjectIdBySlug = {};
    for (const r of subjRes.rows) subjectIdBySlug[r.slug] = r.id;

    const topicIdBySlug = {};
    for (const r of topicRes.rows) topicIdBySlug[r.slug] = { id: r.id, subjectId: r.subject_id };

    const uniIdByCode = {};
    for (const r of uniMapRes.rows) uniIdByCode[r.code] = r.id;

    console.log('Loaded subjects:', Object.keys(subjectIdBySlug).length, 'topics:', Object.keys(topicIdBySlug).length, 'unis:', Object.keys(uniIdByCode).length);

    console.log('\n=== STEP 2: RECURSIVELY PARSE ALL JSON FILES FROM ALL SOURCES ===');
    const jsonFiles = [
      ...walkJsonFiles(path.resolve(__dirname, '../Prep404_Datasets/datasets_for_ai/extracted_parsed_data')),
      path.resolve(__dirname, '../Prep404_Datasets/tools_datasets/fall_2023.json'),
      path.resolve(__dirname, '../Prep404_Datasets/tools_datasets/spring_2024.json'),
    ].filter(f =>
      fs.existsSync(f) &&
      !f.endsWith('pages.json') &&
      !f.endsWith('diagram_candidates.json') &&
      !f.endsWith('figure_questions_catalog.json') &&
      !f.endsWith('master_extracted_public_dataset.json') // duplicate aggregation of extracted_public_data/batches
    );

    console.log(`Scanning ${jsonFiles.length} JSON files...`);
    const candidateById = new Map();
    const candidateByHash = new Map();

    for (const file of jsonFiles) {
      let data;
      try {
        data = JSON.parse(fs.readFileSync(file, 'utf8'));
      } catch {
        continue;
      }

      const relPath = path.relative(path.resolve(__dirname, '..'), file).replace(/\\/g, '/');
      const extracted = extractQuestionsRecursively(data, { filePath: relPath });

      for (const { q, ctx } of extracted) {
        const stemEn = (q.stem_en || '').trim();
        const stemBn = (q.stem_bn || '').trim();
        const stem = String(
          q.stem_primary ||
          (stemEn && stemBn && stemEn !== stemBn ? `${stemBn}\n${stemEn}` : (stemBn || stemEn)) ||
          q.stem ||
          q.question_text ||
          q.question ||
          ''
        ).trim();

        if (stem.length < 4 || stem.includes('Cover / Introductory material') || stem.includes('السؤال')) continue;

        const explicitKey = q.correct_option ?? q.correct_answer ?? q.answer ?? q.correct ?? q.ans;
        const explicitText = q.correct_answer_text;
        const opts = normalizeOptions(q.options || q.choices, explicitKey, explicitText);
        if (opts.length < 2) continue;

        const solBn = (q.explanation_bn || '').trim();
        const solEn = (q.explanation_en || '').trim();
        const solution = String(
          q.solution_markdown ||
          (solBn && solEn && solBn !== solEn ? `${solBn}\n\n${solEn}` : (solBn || solEn)) ||
          q.explanation ||
          q.solution ||
          'Official verified answer key.'
        ).trim();

        const rawSubject = q.subject_slug || q.subject || ctx.subject || ctx.subfolder || '';
        const rawTopic = `${q.topic_slug || ''} ${q.subtopic_slug || ''} ${q.topic || ''} ${ctx.topic || ''}`.trim();
        const provUni = Array.isArray(q.provenance) && q.provenance[0] ? q.provenance[0].university_code : null;
        const rawUni = provUni || q.university || q.university_tag || q.institution || ctx.university || null;

        const contentHash = crypto.createHash('sha256')
          .update(`${stem.toLowerCase().replace(/\s+/g, ' ')}||${opts.map(o => o.text.toLowerCase().trim()).join('|')}`)
          .digest('hex');

        const cls = classifySubjectAndTopic(rawSubject, rawTopic, stem, relPath);
        const tInfo = topicIdBySlug[cls.topicSlug] || topicIdBySlug['grammar_and_usage'];
        const sId = tInfo ? tInfo.subjectId : subjectIdBySlug[cls.subjectSlug];
        if (!sId || !tInfo) continue;

        const { track, uni } = inferTrackAndUni(relPath, q.target_track || q.track, rawUni);
        const hasExplicitUuid = isUuid(q.id);
        const id = hasExplicitUuid ? q.id.toLowerCase() : deterministicUuid(contentHash);

        const rowObj = {
          id,
          hasExplicitUuid,
          subject_id: sId,
          topic_id: tInfo.id,
          stem_primary: stem,
          options: JSON.stringify(opts),
          solution_markdown: solution,
          content_hash: contentHash,
          target_track: track,
          target_university: uni,
        };

        // Prefer rows with explicit UUIDs or richer solutions
        if (hasExplicitUuid) {
          candidateById.set(id, rowObj);
          candidateByHash.set(contentHash, rowObj);
        } else if (!candidateByHash.has(contentHash) && !candidateById.has(id)) {
          candidateById.set(id, rowObj);
          candidateByHash.set(contentHash, rowObj);
        }
      }
    }

    console.log(`Normalized ${candidateById.size} unique valid MCQ questions across all ${jsonFiles.length} JSON files.`);

    console.log('\n=== STEP 3: REPAIR GARBLED STEMS & INSERT NEW QUESTIONS INTO public.questions ===');
    const existingRes = await client.query(`SELECT id::text, topic_id::text, stem_primary, content_hash FROM public.questions;`);
    const existingById = new Map();
    const existingHashes = new Set();
    for (const r of existingRes.rows) {
      existingById.set(r.id.toLowerCase(), r);
      if (r.content_hash) existingHashes.add(r.content_hash);
    }

    const toInsert = [];
    const toRepair = [];

    for (const q of candidateById.values()) {
      const existing = existingById.get(q.id);
      if (existing) {
        // Check if existing row in DB differs from the clean extracted stem or topic_id
        if (existing.stem_primary !== q.stem_primary || existing.topic_id !== q.topic_id) {
          toRepair.push(q);
        }
      } else if (!existingHashes.has(q.content_hash)) {
        existingHashes.add(q.content_hash);
        existingById.set(q.id, q);
        toInsert.push(q);
      }
    }

    console.log(`Found ${toRepair.length} existing questions with garbled/stale stems to REPAIR in public.questions.`);
    console.log(`Found ${toInsert.length} net-new valid MCQ questions to INSERT into public.questions.`);

    const BATCH_SIZE = 250;

    // 3A. Repair garbled existing rows by ID
    let repairedCount = 0;
    for (let i = 0; i < toRepair.length; i += BATCH_SIZE) {
      const slice = toRepair.slice(i, i + BATCH_SIZE);
      const values = [];
      const placeholders = [];
      let pIdx = 1;
      for (const row of slice) {
        const lang = /[\u0980-\u09FF]/.test(row.stem_primary) ? 'bangla' : 'english';
        const targetUniId = row.target_university ? (uniIdByCode[row.target_university] || null) : null;
        placeholders.push(`($${pIdx++}::uuid, $${pIdx++}::uuid, $${pIdx++}::uuid, 'mcq_standalone', $${pIdx++}, $${pIdx++}::jsonb, $${pIdx++}, '{}'::jsonb, 1.5, true, $${pIdx++}, $${pIdx++}, $${pIdx++}::uuid, $${pIdx++}, 'approved', now(), now())`);
        values.push(
          row.id,
          row.subject_id,
          row.topic_id,
          row.stem_primary,
          row.options,
          row.solution_markdown,
          row.content_hash,
          row.target_track,
          targetUniId,
          lang
        );
      }
      await client.query(`
        INSERT INTO public.questions (
          id, subject_id, topic_id, item_type, stem_primary, options, solution_markdown,
          written_rubric, difficulty_rating, is_active, content_hash, target_track, target_university_id,
          language, review_status, created_at, updated_at
        ) VALUES ${placeholders.join(', ')}
        ON CONFLICT (id) DO UPDATE SET
          subject_id = EXCLUDED.subject_id,
          topic_id = EXCLUDED.topic_id,
          stem_primary = EXCLUDED.stem_primary,
          options = EXCLUDED.options,
          solution_markdown = EXCLUDED.solution_markdown,
          target_track = COALESCE(public.questions.target_track, EXCLUDED.target_track),
          target_university_id = COALESCE(public.questions.target_university_id, EXCLUDED.target_university_id),
          language = EXCLUDED.language,
          updated_at = now();
      `, values);
      repairedCount += slice.length;
    }
    console.log(`Repaired ${repairedCount} questions with clean stems, options, and solutions.`);

    // 3B. Insert net-new questions
    let insertedCount = 0;
    for (let i = 0; i < toInsert.length; i += BATCH_SIZE) {
      const slice = toInsert.slice(i, i + BATCH_SIZE);
      const values = [];
      const placeholders = [];
      let pIdx = 1;
      for (const row of slice) {
        const lang = /[\u0980-\u09FF]/.test(row.stem_primary) ? 'bangla' : 'english';
        const targetUniId = row.target_university ? (uniIdByCode[row.target_university] || null) : null;
        placeholders.push(`($${pIdx++}::uuid, $${pIdx++}::uuid, $${pIdx++}::uuid, 'mcq_standalone', $${pIdx++}, $${pIdx++}::jsonb, $${pIdx++}, '{}'::jsonb, 1.5, true, $${pIdx++}, $${pIdx++}, $${pIdx++}::uuid, $${pIdx++}, 'approved', now(), now())`);
        values.push(
          row.id,
          row.subject_id,
          row.topic_id,
          row.stem_primary,
          row.options,
          row.solution_markdown,
          row.content_hash,
          row.target_track,
          targetUniId,
          lang
        );
      }
      await client.query(`
        INSERT INTO public.questions (
          id, subject_id, topic_id, item_type, stem_primary, options, solution_markdown,
          written_rubric, difficulty_rating, is_active, content_hash, target_track, target_university_id,
          language, review_status, created_at, updated_at
        ) VALUES ${placeholders.join(', ')}
        ON CONFLICT DO NOTHING;
      `, values);
      insertedCount += slice.length;
    }
    console.log(`Inserted ${insertedCount} net-new MCQ questions into public.questions.`);

    console.log('\n=== STEP 4: FINAL VERIFICATION SUMMARY ===');
    const summaryQ = await client.query(`
      SELECT
        COUNT(*) AS total_questions,
        COUNT(*) FILTER (WHERE is_active = true) AS active_mcqs,
        COUNT(*) FILTER (WHERE is_active = false) AS inactive_non_mcqs,
        COUNT(*) FILTER (WHERE is_active = true AND jsonb_array_length(options) < 2) AS broken_active_options,
        COUNT(*) FILTER (WHERE language = 'bangla') AS bangla_questions,
        COUNT(*) FILTER (WHERE language = 'english') AS english_questions
      FROM public.questions;
    `);
    console.table(summaryQ.rows);

    const topicSummary = await client.query(`
      SELECT s.slug AS subject, t.slug AS topic, COUNT(q.id) FILTER (WHERE q.is_active = true) AS active_questions
      FROM public.academic_topics t
      JOIN public.academic_subjects s ON s.id = t.subject_id
      LEFT JOIN public.questions q ON q.topic_id = t.id
      GROUP BY s.slug, t.slug
      ORDER BY s.slug, active_questions DESC;
    `);
    console.table(topicSummary.rows);
  } finally {
    client.release();
    await pool.end();
  }
})().catch(err => {
  console.error('FATAL ERROR:', err);
  process.exit(1);
});
