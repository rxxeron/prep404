const pptxgen = require('pptxgenjs');
const path = require('path');
const fs = require('fs');

async function createDeck() {
  const pres = new pptxgen();
  pres.layout = 'LAYOUT_16x9'; // 10 x 5.625 inches
  pres.author = 'PREP404 Founder Team';
  pres.company = 'PREP404 - FAILURE NOT FOUND';
  pres.title = 'PREP404 Master Pitch Deck';

  // Palette definition: Clean Cyber Minimalist
  const C = {
    bgDark: '070B14',       // Ultra deep obsidian
    cardBg: '111928',       // Crisp elevated slate card
    cardBorder: '1F2A3E',   // Sharp border
    accentCyan: '00F2FE',   // Electric Cyan
    accentBlue: '3B82F6',   // High-tech Blue
    accentPurple: 'A855F7', // Neon Purple
    accentEmerald: '10B981',// High-voltage Emerald
    accentAmber: 'F59E0B',  // Vivid Amber
    accentRose: 'F43F5E',   // Crimson Rose
    textLight: 'FFFFFF',    // Crisp Pure White
    textMuted: '94A3B8',    // Slate light
    textDim: '64748B',      // Slate dim
  };

  const assetDir = path.resolve(__dirname, 'assets');
  const imgHero = path.join(assetDir, 'hero_brand.jpg');
  const imgTimeline = path.join(assetDir, 'timeline_roadmap.jpg');
  const imgArena = path.join(assetDir, 'daily_arena.jpg');
  const imgMultiAI = path.join(assetDir, 'multi_ai.jpg');

  // Helper: Visual Base Slide Header
  function addBaseSlide(title, subtitle, category = 'PREP404 PLATFORM STRATEGY') {
    const slide = pres.addSlide();
    slide.bkgd = C.bgDark;

    // Category Pill
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 0.4, w: 2.6, h: 0.32,
      fill: { color: '162238' },
      line: { color: C.accentCyan, width: 1 },
      rectRadius: 0.16
    });
    slide.addText(category, {
      x: 0.8, y: 0.4, w: 2.6, h: 0.32,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentCyan, bold: true, align: 'center', valign: 'middle'
    });

    // Big Bold Title (punchy, less text)
    slide.addText(title, {
      x: 0.8, y: 0.78, w: 8.4, h: 0.55,
      fontSize: 23, fontFace: 'Arial Black', color: C.textLight, valign: 'top'
    });

    // Short Visual Subtitle
    if (subtitle) {
      slide.addText(subtitle, {
        x: 0.8, y: 1.35, w: 8.4, h: 0.32,
        fontSize: 12, fontFace: 'Arial', color: C.textMuted, valign: 'top'
      });
    }

    // Bottom Watermark
    slide.addText('PREP404  |  FAILURE NOT FOUND  •  STRICTLY CONFIDENTIAL', {
      x: 0.8, y: 5.25, w: 6.0, h: 0.25,
      fontSize: 8.5, fontFace: 'Arial', color: C.textDim
    });

    return slide;
  }

  // ==========================================
  // SLIDE 1: COVER SLIDE (CLEAN & PUNCHY)
  // ==========================================
  {
    const slide = pres.addSlide();
    slide.bkgd = C.bgDark;

    // Right visual hero image
    if (fs.existsSync(imgHero)) {
      slide.addImage({
        path: imgHero,
        x: 5.1, y: 0.5, w: 4.4, h: 4.6,
        sizing: { type: 'contain' }
      });
    }

    // Status Pill
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 0.7, w: 3.6, h: 0.36,
      fill: { color: '111928' },
      line: { color: C.accentCyan, width: 1.5 },
      rectRadius: 0.18
    });
    slide.addText('STATUS: ERROR 404 OVERRIDDEN', {
      x: 0.8, y: 0.7, w: 3.6, h: 0.36,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentCyan, bold: true, align: 'center', valign: 'middle'
    });

    // Main Logo
    slide.addText('PREP404', {
      x: 0.8, y: 1.25, w: 4.2, h: 1.0,
      fontSize: 48, fontFace: 'Arial Black', color: C.accentCyan, bold: true
    });

    // Tagline
    slide.addText('FAILURE NOT FOUND', {
      x: 0.8, y: 2.25, w: 4.2, h: 0.45,
      fontSize: 20, fontFace: 'Arial Black', color: C.textLight, bold: true
    });

    // Clean Punchy Value Prop
    slide.addText(
      'The Next-Gen AI Platform for High-Stakes MCQ Exams.\n\nDynamic Deadlines  •  Daily Ranked Arena  •  8 Domain AIs',
      {
        x: 0.8, y: 2.75, w: 4.1, h: 0.9,
        fontSize: 12, fontFace: 'Arial', color: C.textMuted
      }
    );

    // Urgent Flagship Badge Box (All 7 Private Unis)
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 3.8, w: 4.1, h: 1.3,
      fill: { color: C.cardBg },
      line: { color: C.accentAmber, width: 1.5 },
      rectRadius: 0.12
    });
    slide.addText('PRIORITY 1 TARGET: NOV 10, 2026', {
      x: 0.95, y: 3.92, w: 3.8, h: 0.28,
      fontSize: 10, fontFace: 'Arial', color: C.accentAmber, bold: true
    });
    slide.addText('Private University Admission Sprint:', {
      x: 0.95, y: 4.2, w: 3.8, h: 0.25,
      fontSize: 10, fontFace: 'Arial', color: C.textLight, bold: true
    });

    // University Pill Badges
    const uniBadges = ['BRAC', 'EWU', 'NSU', 'AIUB', 'IUB', 'UIU', 'AUST'];
    uniBadges.forEach((u, i) => {
      const bx = 0.95 + (i % 4) * 0.92;
      const by = i < 4 ? 4.45 : 4.75;
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: bx, y: by, w: 0.85, h: 0.24,
        fill: { color: '1A2744' },
        line: { color: C.accentCyan, width: 0.8 },
        rectRadius: 0.08
      });
      slide.addText(u, {
        x: bx, y: by, w: 0.85, h: 0.24,
        fontSize: 8.5, fontFace: 'Arial', color: C.accentCyan, bold: true, align: 'center', valign: 'middle'
      });
    });

    slide.addNotes('Welcome to PREP404. Our priority #1 target is the upcoming Nov 10, 2026 Private University Admission sprint covering BRAC, EWU, NSU, AIUB, IUB, UIU, and AUST.');
  }

  // ==========================================
  // SLIDE 2: THE PROBLEM (METRICS & VISUAL CARDS)
  // ==========================================
  {
    const slide = addBaseSlide(
      'WHY 92% OF EXAM CANDIDATES FAIL',
      'The 404 Paradox: Students do not fail from lack of effort, but from structural blindspots.',
      'THE 404 CRISIS'
    );

    const problemCards = [
      {
        stat: '0x',
        title: 'Static Deadlines',
        subtitle: 'No Dynamic Pacing',
        highlight: 'Exam date is fixed (Nov 10), but books never adapt when a day is missed.',
        color: C.accentRose,
        x: 0.8
      },
      {
        stat: '-18%',
        title: 'Score Erosion',
        subtitle: 'Zero Negative Marking Defense',
        highlight: 'Blind guessing without percentile feedback destroys cut-off chances.',
        color: C.accentAmber,
        x: 3.8
      },
      {
        stat: '94%',
        title: 'Generic AI Failure',
        subtitle: 'Hallucinates Local Curricula',
        highlight: 'Standard LLMs cannot parse NCTB, BPSC, or local university exam trap patterns.',
        color: C.accentCyan,
        x: 6.8
      }
    ];

    problemCards.forEach(card => {
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: card.x, y: 1.8, w: 2.8, h: 3.1,
        fill: { color: C.cardBg },
        line: { color: card.color, width: 1.5 },
        rectRadius: 0.15
      });
      // Big Stat Callout
      slide.addText(card.stat, {
        x: card.x + 0.2, y: 2.0, w: 2.4, h: 0.65,
        fontSize: 34, fontFace: 'Arial Black', color: card.color
      });
      // Title
      slide.addText(card.title, {
        x: card.x + 0.2, y: 2.7, w: 2.4, h: 0.35,
        fontSize: 14, fontFace: 'Arial', color: C.textLight, bold: true
      });
      // Subtitle
      slide.addText(card.subtitle, {
        x: card.x + 0.2, y: 3.05, w: 2.4, h: 0.3,
        fontSize: 10, fontFace: 'Arial', color: card.color, bold: true
      });
      // Highlight
      slide.addText(card.highlight, {
        x: card.x + 0.2, y: 3.45, w: 2.4, h: 1.2,
        fontSize: 10.5, fontFace: 'Arial', color: C.textMuted
      });
    });
  }

  // ==========================================
  // SLIDE 3: THE 3 PILLARS (CLEAN ARCHITECTURE)
  // ==========================================
  {
    const slide = addBaseSlide(
      'PREP404: THE DETERMINISTIC MASTERY ENGINE',
      'When an error is predicted, mapped, and solved in advance, failure ceases to exist.',
      'CORE ARCHITECTURE'
    );

    const pillars = [
      {
        num: '01',
        title: 'Dynamic Deadline Timeline',
        tag: 'SELF-HEALING PACING',
        points: ['Backward-mapped from exam date', 'Auto-recalibrates if a day is missed', 'Tailored daily MCQ quotas'],
        color: C.accentCyan,
        x: 0.8
      },
      {
        num: '02',
        title: 'Daily Ranked Arena',
        tag: '8:00 PM SYNCHRONOUS',
        points: ['Live nationwide percentiles', 'Speed vs. accuracy heatmaps', 'Negative marking risk meter'],
        color: C.accentPurple,
        x: 3.8
      },
      {
        num: '03',
        title: '8 Dedicated Sector AIs',
        tag: 'FINE-TUNED DOMAINS',
        points: ['Zero generic hallucinations', 'Ingests 15-year past question archives', 'Instant Cognitive Error Autopsy'],
        color: C.accentEmerald,
        x: 6.8
      }
    ];

    pillars.forEach(p => {
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: p.x, y: 1.8, w: 2.8, h: 2.4,
        fill: { color: C.cardBg },
        line: { color: p.color, width: 1.5 },
        rectRadius: 0.15
      });
      slide.addText(p.num, {
        x: p.x + 0.2, y: 1.95, w: 2.4, h: 0.45,
        fontSize: 24, fontFace: 'Arial Black', color: p.color
      });
      slide.addText(p.title, {
        x: p.x + 0.2, y: 2.4, w: 2.4, h: 0.35,
        fontSize: 13, fontFace: 'Arial', color: C.textLight, bold: true
      });
      slide.addText(p.tag, {
        x: p.x + 0.2, y: 2.75, w: 2.4, h: 0.25,
        fontSize: 8.5, fontFace: 'Arial', color: p.color, bold: true
      });
      const bulletText = p.points.map(pt => `• ${pt}`).join('\n');
      slide.addText(bulletText, {
        x: p.x + 0.2, y: 3.05, w: 2.4, h: 1.0,
        fontSize: 9.5, fontFace: 'Arial', color: C.textMuted
      });
    });

    // Visual Flow Strip
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 4.4, w: 8.8, h: 0.7,
      fill: { color: '131E35' },
      line: { color: C.accentCyan, width: 1 },
      rectRadius: 0.1
    });
    slide.addText('CLOSED LOOP:  Target Date  →  Dynamic Daily Plan  →  Daily Timed Arena  →  AI Error Autopsy  →  Zero Failure', {
      x: 0.9, y: 4.45, w: 8.6, h: 0.6,
      fontSize: 10.5, fontFace: 'Arial', color: C.textLight, bold: true, align: 'center', valign: 'middle'
    });
  }

  // ==========================================
  // SLIDE 4: PILLAR 1 - DYNAMIC TIMELINE (VISUAL)
  // ==========================================
  {
    const slide = addBaseSlide(
      'PILLAR 1: DEADLINE-ENGINEERED TIMELINES',
      'Individualized daily roadmaps calibrated backwards from your target exam date.',
      'FEATURE HIGHLIGHT'
    );

    // Left Visual Image
    if (fs.existsSync(imgTimeline)) {
      slide.addImage({
        path: imgTimeline,
        x: 0.8, y: 1.8, w: 4.2, h: 3.2,
        sizing: { type: 'contain' }
      });
    }

    // Right Visual Stage Cards
    const stages = [
      { num: 'PHASE 1', title: 'Foundation & High-Yield Rebuilding', desc: 'Identifies concept voids via 30-min baseline audit', color: C.accentCyan },
      { num: 'PHASE 2', title: 'Question Types & Distractor Defense', desc: 'Deconstructs tricky distractors and speed shortcuts', color: C.accentBlue },
      { num: 'PHASE 3', title: 'The Arena Timed Sprint', desc: 'Daily synchronous timed mock tests under pressure', color: C.accentPurple },
      { num: 'PHASE 4', title: 'Peak Readiness & Full Mocks', desc: 'Predictive cut-off simulation and calm protocol', color: C.accentEmerald }
    ];

    stages.forEach((st, i) => {
      const y = 1.8 + i * 0.78;
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: 5.2, y: y, w: 4.4, h: 0.7,
        fill: { color: C.cardBg },
        line: { color: st.color, width: 1 },
        rectRadius: 0.1
      });
      slide.addText(st.num, {
        x: 5.35, y: y + 0.1, w: 1.1, h: 0.22,
        fontSize: 8.5, fontFace: 'Arial', color: st.color, bold: true
      });
      slide.addText(st.title, {
        x: 6.45, y: y + 0.08, w: 3.0, h: 0.26,
        fontSize: 11, fontFace: 'Arial', color: C.textLight, bold: true
      });
      slide.addText(st.desc, {
        x: 5.35, y: y + 0.35, w: 4.1, h: 0.28,
        fontSize: 9, fontFace: 'Arial', color: C.textMuted
      });
    });
  }

  // ==========================================
  // SLIDE 5: PILLAR 2 - THE ARENA (VISUAL & STATS)
  // ==========================================
  {
    const slide = addBaseSlide(
      'PILLAR 2: DAILY RANKED ARENA & TELEMETRY',
      'Synchronous 8:00 PM nationwide mock exams: esports-grade pressure conditioning.',
      'FEATURE HIGHLIGHT'
    );

    // Left Visual Image
    if (fs.existsSync(imgArena)) {
      slide.addImage({
        path: imgArena,
        x: 0.8, y: 1.8, w: 4.2, h: 3.2,
        sizing: { type: 'contain' }
      });
    }

    // Right 4 Metric Callout Cards
    const metrics = [
      { label: '8:00 PM WINDOW', val: 'Synchronous', desc: 'Authentic exam adrenaline; zero answer leakage' },
      { label: 'TELEMETRY', val: 'Speed vs Acc', desc: 'Pinpoints rushed errors vs. time trap paralysis' },
      { label: 'RISK CONTROL', val: 'Negative Marking', desc: 'Displays exact marks lost to careless guessing' },
      { label: 'ML PREDICTOR', val: 'PRI Index', desc: 'Predictive probability of clearing official cutoff' }
    ];

    metrics.forEach((m, idx) => {
      const col = idx % 2;
      const row = Math.floor(idx / 2);
      const mx = 5.2 + col * 2.25;
      const my = 1.8 + row * 1.55;

      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: mx, y: my, w: 2.15, h: 1.45,
        fill: { color: C.cardBg },
        line: { color: idx === 0 ? C.accentCyan : idx === 1 ? C.accentPurple : idx === 2 ? C.accentAmber : C.accentEmerald, width: 1.2 },
        rectRadius: 0.12
      });
      slide.addText(m.label, {
        x: mx + 0.15, y: my + 0.15, w: 1.85, h: 0.22,
        fontSize: 8.5, fontFace: 'Arial', color: C.textDim, bold: true
      });
      slide.addText(m.val, {
        x: mx + 0.15, y: my + 0.4, w: 1.85, h: 0.35,
        fontSize: 13, fontFace: 'Arial Black', color: C.textLight
      });
      slide.addText(m.desc, {
        x: mx + 0.15, y: my + 0.8, w: 1.85, h: 0.55,
        fontSize: 9, fontFace: 'Arial', color: C.textMuted
      });
    });
  }

  // ==========================================
  // SLIDE 6: PILLAR 3 - 8 SECTOR AI MODELS
  // ==========================================
  {
    const slide = addBaseSlide(
      'PILLAR 3: 8 SPECIALIZED DOMAIN AI MODELS',
      'Why generic AI fails: high-stakes exams demand custom fine-tuning and local syllabus RAG.',
      'AI ARCHITECTURE'
    );

    // Left Visual Image
    if (fs.existsSync(imgMultiAI)) {
      slide.addImage({
        path: imgMultiAI,
        x: 0.8, y: 1.8, w: 4.2, h: 3.2,
        sizing: { type: 'contain' }
      });
    }

    // Right: 8 Domain Pills in a clean grid
    const domainList = [
      { num: 'P1', name: 'Private Uni AI', tag: 'BRAC • EWU • NSU • AIUB • IUB • UIU • AUST', color: C.accentCyan },
      { num: 'P2', name: 'Digital SAT AI', tag: 'CollegeBoard Adaptive Routing & Cambridge', color: C.accentPurple },
      { num: 'P3', name: 'HSC 2027 AI', tag: '2-Year Longitudinal Board Exam Mastery', color: C.accentEmerald },
      { num: 'P4', name: 'Public Uni AI', tag: 'DU, BUET, Medical & GST Cluster', color: C.accentBlue },
      { num: 'P5', name: 'SSC Foundation AI', tag: 'GPA 5.0 Assurance & NDC Screening', color: C.accentAmber },
      { num: 'P6', name: 'GRE & GMAT AI', tag: '99th-Percentile Benchmark & Trap Defense', color: C.accentCyan },
      { num: 'P7', name: 'Govt Job Exam AI', tag: 'Bank AD, Primary & NTRCA Speed Hacks', color: C.accentPurple },
      { num: 'P8', name: 'BCS Cadre AI', tag: '200-Mark 10-Subject RAG & Cutoff Calibrator', color: C.accentEmerald }
    ];

    domainList.forEach((d, i) => {
      const y = 1.8 + i * 0.39;
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: 5.2, y: y, w: 4.4, h: 0.35,
        fill: { color: C.cardBg },
        line: { color: d.color, width: 0.8 },
        rectRadius: 0.08
      });
      slide.addText(d.num, {
        x: 5.3, y: y, w: 0.45, h: 0.35,
        fontSize: 8.5, fontFace: 'Arial Black', color: d.color, valign: 'middle'
      });
      slide.addText(d.name, {
        x: 5.75, y: y, w: 1.6, h: 0.35,
        fontSize: 9.5, fontFace: 'Arial', color: C.textLight, bold: true, valign: 'middle'
      });
      slide.addText(d.tag, {
        x: 7.35, y: y, w: 2.2, h: 0.35,
        fontSize: 8, fontFace: 'Arial', color: C.textMuted, valign: 'middle', align: 'right'
      });
    });
  }

  // ==========================================
  // SLIDE 7: PRIORITY 1: PRIVATE UNIVERSITIES (ALL 7 HIGHLIGHTED)
  // ==========================================
  {
    const slide = addBaseSlide(
      'PRIORITY 1: PRIVATE UNIVERSITY ADMISSION',
      'Target Deadline: November 10, 2026  •  Immediate 7-Day Sprint Curriculum',
      'STRATEGIC PRIORITY #1'
    );

    // Target Universities Banner with all 7 Badges
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 1.75, w: 8.8, h: 0.85,
      fill: { color: C.cardBg },
      line: { color: C.accentCyan, width: 1.5 },
      rectRadius: 0.12
    });

    slide.addText('TARGET INSTITUTIONS (COVERED IN PRIORITY 1):', {
      x: 1.0, y: 1.85, w: 8.4, h: 0.22,
      fontSize: 9, fontFace: 'Arial', color: C.textDim, bold: true
    });

    const privateUnis = [
      { code: 'BRAC', name: 'BRAC University' },
      { code: 'EWU', name: 'East West University' },
      { code: 'NSU', name: 'North South University' },
      { code: 'AIUB', name: 'American International Uni' },
      { code: 'IUB', name: 'Independent Uni Bangladesh' },
      { code: 'UIU', name: 'United International Uni' },
      { code: 'AUST', name: 'Ahsanullah Uni of Science & Tech' }
    ];

    privateUnis.forEach((u, i) => {
      const ux = 1.0 + i * 1.2;
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: ux, y: 2.12, w: 1.12, h: 0.36,
        fill: { color: '1A2744' },
        line: { color: C.accentCyan, width: 1 },
        rectRadius: 0.08
      });
      slide.addText(u.code, {
        x: ux, y: 2.12, w: 1.12, h: 0.36,
        fontSize: 10, fontFace: 'Arial Black', color: C.accentCyan, align: 'center', valign: 'middle'
      });
    });

    // 3 Visual Pillar Cards
    const p1Pillars = [
      {
        title: 'Math Aptitude (No-Calc)',
        color: C.accentCyan,
        x: 0.8,
        points: ['Algebra & Geometry shortcuts', 'AUST Engineering Math module', 'Rapid 45-second mental math']
      },
      {
        title: 'English & Grammar Traps',
        color: C.accentPurple,
        x: 3.8,
        points: ['Subject-Verb & Parallelism rules', 'Sentence Completion vocab traps', 'Reading Comprehension timing']
      },
      {
        title: '7-Day Ultra Sprint',
        color: C.accentAmber,
        x: 6.8,
        points: ['Daily 8 PM live ranked mock exams', 'Predictive cut-off simulation', 'Instant AI Error Autopsy']
      }
    ];

    p1Pillars.forEach(p => {
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: p.x, y: 2.8, w: 2.8, h: 2.25,
        fill: { color: C.cardBg },
        line: { color: p.color, width: 1.2 },
        rectRadius: 0.12
      });
      slide.addText(p.title, {
        x: p.x + 0.2, y: 2.95, w: 2.4, h: 0.35,
        fontSize: 12.5, fontFace: 'Arial', color: p.color, bold: true
      });
      const bulletText = p.points.map(pt => `• ${pt}`).join('\n\n');
      slide.addText(bulletText, {
        x: p.x + 0.2, y: 3.4, w: 2.4, h: 1.5,
        fontSize: 10, fontFace: 'Arial', color: C.textLight
      });
    });
  }

  // ==========================================
  // SLIDE 8: PRIORITY 2: SAT & ENGLISH MEDIUM
  // ==========================================
  {
    const slide = addBaseSlide(
      'PRIORITY 2: SAT & ENGLISH MEDIUM TRACK',
      'Digital SAT Adaptive Simulator  •  Cambridge & Edexcel O/A Levels  •  English Version',
      'STRATEGIC PRIORITY #2'
    );

    const satCards = [
      {
        title: 'CollegeBoard Adaptive Engine',
        tag: 'MODULE 1 & 2 ROUTING',
        desc: 'Replicates multi-stage difficulty routing: performance on Module 1 decides if the student receives the higher-scoring Module 2.',
        color: C.accentPurple,
        x: 0.8
      },
      {
        title: 'Reading, Writing & Math',
        tag: 'DESMOS & RHETORIC',
        desc: 'Craft & Structure, Information & Ideas, Algebra, Advanced Math, and built-in Desmos graphing calculator optimization hacks.',
        color: C.accentCyan,
        x: 3.8
      },
      {
        title: 'High-Score Benchmark (1500+)',
        tag: 'PREMIUM COHORT',
        desc: 'Designed for elite English Medium and English Version candidates targeting US/UK scholarships and top domestic programs.',
        color: C.accentEmerald,
        x: 6.8
      }
    ];

    satCards.forEach(c => {
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: c.x, y: 1.8, w: 2.8, h: 3.1,
        fill: { color: C.cardBg },
        line: { color: c.color, width: 1.5 },
        rectRadius: 0.15
      });
      slide.addText(c.tag, {
        x: c.x + 0.2, y: 2.0, w: 2.4, h: 0.25,
        fontSize: 8.5, fontFace: 'Arial', color: c.color, bold: true
      });
      slide.addText(c.title, {
        x: c.x + 0.2, y: 2.3, w: 2.4, h: 0.45,
        fontSize: 13.5, fontFace: 'Arial', color: C.textLight, bold: true
      });
      slide.addText(c.desc, {
        x: c.x + 0.2, y: 2.85, w: 2.4, h: 1.8,
        fontSize: 10.5, fontFace: 'Arial', color: C.textMuted
      });
    });
  }

  // ==========================================
  // SLIDE 9: PRIORITIES 3 & 4: HSC 2027 & PUBLIC UNIS
  // ==========================================
  {
    const slide = addBaseSlide(
      'PRIORITIES 3 & 4: HSC 2027 & PUBLIC UNIVERSITIES',
      'The largest student pipeline in Bangladesh: 2-year board prep transitioning to admission war rooms.',
      'STRATEGIC PRIORITIES #3 & #4'
    );

    // Split Cards
    // Priority 3: HSC 2027
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentEmerald, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 3: HSC BATCH 2027', {
      x: 1.0, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentEmerald, bold: true
    });
    slide.addText('2-Year Longitudinal Board Mastery', {
      x: 1.0, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p3Pts = [
      '• Science, Commerce & Humanities: Physics, Chem, Math, Bio, ICT, Accounting, Bangla & English.',
      '• Chapter-by-Chapter MCQ Engine: Classifies 15 years of board questions and top college test papers.',
      '• Dual Benefit: Secures GPA 5.0 while building deep conceptual groundwork for university admissions.'
    ];
    slide.addText(p3Pts.join('\n\n'), {
      x: 1.0, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });

    // Priority 4: Public Uni
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 5.3, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentBlue, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 4: PUBLIC UNIVERSITY ADMISSION', {
      x: 5.5, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentBlue, bold: true
    });
    slide.addText('DU, Medical, BUET & GST War Rooms', {
      x: 5.5, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p4Pts = [
      '• Target Verticals: Dhaka University (Ka, Kha, Ga, IBA), Medical (MBBS/BDS), BUET/CKRUET Engineering, GST Cluster.',
      '• Negative Marking Defense (-0.25): High-stakes cut-off training prevents marks lost to reckless guessing.',
      '• 25-Year Admission Archives: Unit-specific weights and speed-solving hacks for 45-second questions.'
    ];
    slide.addText(p4Pts.join('\n\n'), {
      x: 5.5, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });
  }

  // ==========================================
  // SLIDE 10: PRIORITIES 5 & 6: SSC (HSC 2028) & GRE/GMAT
  // ==========================================
  {
    const slide = addBaseSlide(
      'PRIORITIES 5 & 6: SSC FOUNDATION & GLOBAL GRAD',
      'From secondary school conceptual bridge to elite international graduate admissions.',
      'STRATEGIC PRIORITIES #5 & #6'
    );

    // Priority 5: SSC Batch
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentAmber, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 5: SSC BATCH (FUTURE HSC 2028)', {
      x: 1.0, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentAmber, bold: true
    });
    slide.addText('Foundation Mastery & College Screening', {
      x: 1.0, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p5Pts = [
      '• GPA 5.0 Assurance: General Math, Higher Math, Physics, Chem, Bio syllabus mastery.',
      '• Elite College Screenings: Specialized modules for Notre Dame College (NDC), Holy Cross, and St. Joseph.',
      '• Conceptual Bridge: Identifies and repairs middle school learning voids before college transition.'
    ];
    slide.addText(p5Pts.join('\n\n'), {
      x: 1.0, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });

    // Priority 6: GRE & GMAT
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 5.3, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentCyan, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 6: GRE & GMAT GLOBAL TRACK', {
      x: 5.5, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentCyan, bold: true
    });
    slide.addText('Elite Global Graduate School Standards', {
      x: 5.5, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p6Pts = [
      '• ETS GRE General: Quantitative Reasoning, Verbal Reasoning, Analytical Writing.',
      '• GMAT Focus Edition: Quant, Verbal, and multi-source Data Insights reasoning.',
      '• 99th-Percentile Benchmark: Algorithmic trap detection and 4,000-word high-frequency vocabulary vectors.'
    ];
    slide.addText(p6Pts.join('\n\n'), {
      x: 5.5, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });
  }

  // ==========================================
  // SLIDE 11: PRIORITIES 7 & 8: GOVT JOBS & BCS CADRE
  // ==========================================
  {
    const slide = addBaseSlide(
      'PRIORITIES 7 & 8: GOVT JOBS & BCS PRELIMINARY',
      'The highest-volume recruitment exams in Bangladesh: Bank AD and the 200-Mark BCS Gateway.',
      'STRATEGIC PRIORITIES #7 & #8'
    );

    // Priority 7: Govt Job Exams
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 0.8, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentPurple, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 7: GOVERNMENT JOB RECRUITMENT', {
      x: 1.0, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentPurple, bold: true
    });
    slide.addText('Bank AD, Primary Teacher & NTRCA', {
      x: 1.0, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p7Pts = [
      '• Key Verticals: Bangladesh Bank AD, Combined 8-9 Bank Officer, Primary Assistant Teacher, NTRCA, Non-Cadre.',
      '• 50,000+ Question Matrix: Categorized past questions with daily automated current affairs feeds.',
      '• Speed Elimination Hacks: Rapid unit-digit calculation and mental math without scratch paper.'
    ];
    slide.addText(p7Pts.join('\n\n'), {
      x: 1.0, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });

    // Priority 8: BCS Preliminary
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 5.3, y: 1.8, w: 4.3, h: 3.2,
      fill: { color: C.cardBg },
      line: { color: C.accentEmerald, width: 1.5 },
      rectRadius: 0.15
    });
    slide.addText('PRIORITY 8: BCS PRELIMINARY (200 MARKS)', {
      x: 5.5, y: 2.0, w: 3.9, h: 0.25,
      fontSize: 9.5, fontFace: 'Arial', color: C.accentEmerald, bold: true
    });
    slide.addText('The 10-Subject Cadre Gateway', {
      x: 5.5, y: 2.3, w: 3.9, h: 0.35,
      fontSize: 15, fontFace: 'Arial', color: C.textLight, bold: true
    });
    const p8Pts = [
      '• 10 Distinct Subjects: Bangla (35), English (35), BD Affairs (30), Int. Affairs (20), Geography (10), Science (15), Computer (15), Math (15), Mental Ability (15), Ethics (10).',
      '• Strict -0.50 Penalty Defense: Trains candidates on the safe 120-130 mark cutoff threshold.',
      '• BCS AI Model: Comprehensive retrieval over constitution, Liberation War history, and national economic surveys.'
    ];
    slide.addText(p8Pts.join('\n\n'), {
      x: 5.5, y: 2.75, w: 3.9, h: 2.1,
      fontSize: 10, fontFace: 'Arial', color: C.textMuted
    });
  }

  // ==========================================
  // SLIDE 12: THE 5-STAGE STUDENT FLOW
  // ==========================================
  {
    const slide = addBaseSlide(
      'THE 5-STAGE STUDENT JOURNEY',
      'How students transition from baseline uncertainty to guaranteed exam mastery.',
      'PRODUCT EXPERIENCE'
    );

    const steps = [
      { num: '01', title: 'Target Date', tag: 'ANCHOR', desc: 'Select track & enter exact exam date (Nov 10, 2026)', color: C.accentCyan },
      { num: '02', title: 'Audit', tag: 'DIAGNOSTIC', desc: '30-minute test identifies concept voids', color: C.accentBlue },
      { num: '03', title: 'Dynamic Plan', tag: 'SELF-HEALING', desc: 'Personalized daily quotas auto-adjust nightly', color: C.accentPurple },
      { num: '04', title: 'Daily Arena', tag: '8:00 PM LIVE', desc: 'Live timed mock with national percentiles', color: C.accentAmber },
      { num: '05', title: 'AI Autopsy', tag: 'ZERO FAILURE', desc: 'Deconstructs errors & assigns 3 micro-drills', color: C.accentEmerald }
    ];

    steps.forEach((s, idx) => {
      const x = 0.8 + idx * 1.76;
      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: x, y: 1.9, w: 1.65, h: 2.9,
        fill: { color: C.cardBg },
        line: { color: s.color, width: 1.5 },
        rectRadius: 0.12
      });

      slide.addText(s.num, {
        x: x + 0.1, y: 2.1, w: 1.45, h: 0.4,
        fontSize: 22, fontFace: 'Arial Black', color: s.color, align: 'center'
      });
      slide.addText(s.tag, {
        x: x + 0.1, y: 2.55, w: 1.45, h: 0.22,
        fontSize: 7.5, fontFace: 'Arial', color: s.color, bold: true, align: 'center'
      });
      slide.addText(s.title, {
        x: x + 0.1, y: 2.8, w: 1.45, h: 0.35,
        fontSize: 11.5, fontFace: 'Arial', color: C.textLight, bold: true, align: 'center'
      });
      slide.addText(s.desc, {
        x: x + 0.1, y: 3.25, w: 1.45, h: 1.3,
        fontSize: 9, fontFace: 'Arial', color: C.textMuted, align: 'center'
      });
    });
  }

  // ==========================================
  // SLIDE 13: TECHNICAL MOAT & DEFENSE
  // ==========================================
  {
    const slide = addBaseSlide(
      'TECHNICAL ARCHITECTURE & DEFENSIVE MOATS',
      'Engineered for extreme localized accuracy, low latency, and uncompromising test integrity.',
      'TECHNOLOGY STACK'
    );

    const moats = [
      {
        tag: 'AI MOAT',
        title: 'Domain-Fine-Tuned LLMs + Local RAG',
        desc: 'Dedicated vector databases for NCTB textbooks, BPSC archives, and CollegeBoard frameworks. Zero hallucinations.',
        color: C.accentCyan
      },
      {
        tag: 'SCALE',
        title: 'WebSocket Real-Time Exam Engine',
        desc: 'Sustains 100,000+ simultaneous test takers at 8:00 PM with sub-50ms leaderboard update latency.',
        color: C.accentPurple
      },
      {
        tag: 'INTEGRITY',
        title: 'Proctored Anti-Cheat Shield',
        desc: 'Browser lock, tab-switching telemetry, and response-cadence anomaly AI preserve authentic rank prestige.',
        color: C.accentAmber
      },
      {
        tag: 'PREDICTION',
        title: 'Graph-Based Cognitive Error Maps',
        desc: 'Maps 12,000+ syllabus concept nodes to predict student failure probabilities before test day.',
        color: C.accentEmerald
      }
    ];

    moats.forEach((m, idx) => {
      const col = idx % 2;
      const row = Math.floor(idx / 2);
      const x = 0.8 + col * 4.5;
      const y = 1.8 + row * 1.6;

      slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
        x: x, y: y, w: 4.3, h: 1.45,
        fill: { color: C.cardBg },
        line: { color: m.color, width: 1.2 },
        rectRadius: 0.12
      });

      slide.addText(m.tag, {
        x: x + 0.2, y: y + 0.15, w: 1.5, h: 0.22,
        fontSize: 8.5, fontFace: 'Arial', color: m.color, bold: true
      });
      slide.addText(m.title, {
        x: x + 0.2, y: y + 0.42, w: 3.9, h: 0.3,
        fontSize: 12, fontFace: 'Arial', color: C.textLight, bold: true
      });
      slide.addText(m.desc, {
        x: x + 0.2, y: y + 0.75, w: 3.9, h: 0.6,
        fontSize: 9.5, fontFace: 'Arial', color: C.textMuted
      });
    });
  }

  // ==========================================
  // SLIDE 14: CONCLUSION & THE PROMISE
  // ==========================================
  {
    const slide = pres.addSlide();
    slide.bkgd = C.bgDark;

    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x: 1.2, y: 0.7, w: 7.6, h: 4.2,
      fill: { color: C.cardBg },
      line: { color: C.accentCyan, width: 2 },
      rectRadius: 0.2
    });

    slide.addText('PREP404', {
      x: 1.5, y: 1.0, w: 7.0, h: 0.65,
      fontSize: 40, fontFace: 'Arial Black', color: C.accentCyan, bold: true, align: 'center'
    });

    slide.addText('ERROR 404: FAILURE PERMANENTLY REMOVED', {
      x: 1.5, y: 1.7, w: 7.0, h: 0.35,
      fontSize: 14, fontFace: 'Arial', color: C.textLight, bold: true, align: 'center'
    });

    slide.addText(
      'By replacing passive revision with dynamic deadline roadmaps, daily ranked live arena testing, and 8 sector-specialized AI models, PREP404 guarantees examinees walk into test day with unmatched calm and absolute mastery.',
      {
        x: 1.8, y: 2.15, w: 6.4, h: 0.8,
        fontSize: 11, fontFace: 'Arial', color: C.textMuted, align: 'center'
      }
    );

    // 4 Visual Stats
    const stats = [
      { num: '7', label: 'Top Private Unis (P1)' },
      { num: '8', label: 'Specialized AI Models' },
      { num: 'Daily', label: '8:00 PM Ranked Arena' },
      { num: '100%', label: 'Deadline Calibrated' }
    ];

    stats.forEach((st, i) => {
      const sx = 1.6 + i * 1.7;
      slide.addText(st.num, {
        x: sx, y: 3.05, w: 1.6, h: 0.45,
        fontSize: 22, fontFace: 'Arial Black', color: i === 0 ? C.accentCyan : i === 1 ? C.accentPurple : i === 2 ? C.accentAmber : C.accentEmerald, align: 'center'
      });
      slide.addText(st.label, {
        x: sx, y: 3.5, w: 1.6, h: 0.3,
        fontSize: 8.5, fontFace: 'Arial', color: C.textLight, bold: true, align: 'center'
      });
    });

    slide.addText('Get Started: contact@prep404.ai  •  www.prep404.ai  •  Dhaka, Bangladesh', {
      x: 1.5, y: 4.35, w: 7.0, h: 0.25,
      fontSize: 9, fontFace: 'Arial', color: C.accentCyan, align: 'center'
    });
  }

  const outputPath = path.resolve(__dirname, 'PREP404_Failure_Not_Found_Master_Pitch_Deck.pptx');
  const fallbackPath = path.resolve(__dirname, 'PREP404_Pitch_Deck.pptx');
  try {
    await pres.writeFile({ fileName: outputPath });
    console.log('SUCCESS: Generated updated clean PowerPoint deck at:', outputPath);
  } catch (err) {
    if (err.code === 'EBUSY') {
      console.log('Target file locked by viewer; saving to fallback:', fallbackPath);
      await pres.writeFile({ fileName: fallbackPath });
      console.log('SUCCESS: Saved updated clean PowerPoint deck at:', fallbackPath);
    } else {
      throw err;
    }
  }
}

createDeck().catch(err => {
  console.error('Error generating presentation:', err);
  process.exit(1);
});
