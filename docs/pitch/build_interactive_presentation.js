const fs = require('fs');
const path = require('path');

const assetDir = path.resolve(__dirname, 'assets');
const imgHeroB64 = fs.readFileSync(path.join(assetDir, 'hero_brand.jpg')).toString('base64');
const imgTimelineB64 = fs.readFileSync(path.join(assetDir, 'timeline_roadmap.jpg')).toString('base64');
const imgArenaB64 = fs.readFileSync(path.join(assetDir, 'daily_arena.jpg')).toString('base64');
const imgMultiAIB64 = fs.readFileSync(path.join(assetDir, 'multi_ai.jpg')).toString('base64');

const htmlContent = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>PREP404 - FAILURE NOT FOUND | Master Animated Deck</title>
  <script src="https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js"></script>
  <style>
    /* Keyframe Animations */
    @keyframes slideUpFade {
      0% { opacity: 0; transform: translateY(24px) scale(0.98); }
      100% { opacity: 1; transform: translateY(0px) scale(1); }
    }
    @keyframes slideRightFade {
      0% { opacity: 0; transform: translateX(-24px); }
      100% { opacity: 1; transform: translateX(0px); }
    }
    @keyframes pulseGlow {
      0%, 100% { box-shadow: 0 0 15px rgba(0, 242, 254, 0.35), inset 0 0 10px rgba(0, 242, 254, 0.15); }
      50% { box-shadow: 0 0 30px rgba(0, 242, 254, 0.7), inset 0 0 20px rgba(0, 242, 254, 0.3); }
    }
    @keyframes pulsePurple {
      0%, 100% { box-shadow: 0 0 15px rgba(168, 85, 247, 0.35); }
      50% { box-shadow: 0 0 30px rgba(168, 85, 247, 0.7); }
    }
    @keyframes floatCard {
      0%, 100% { transform: translateY(0px); }
      50% { transform: translateY(-6px); }
    }
    @keyframes cyberGrid {
      0% { background-position: 0 0; }
      100% { background-position: 40px 40px; }
    }
    @keyframes ringPulse {
      0% { transform: scale(0.95); opacity: 0.8; }
      50% { transform: scale(1.08); opacity: 0.3; }
      100% { transform: scale(0.95); opacity: 0.8; }
    }

    body {
      background-color: #050811;
      background-image: 
        radial-gradient(circle at 50% 0%, rgba(0, 242, 254, 0.08) 0%, transparent 60%),
        radial-gradient(circle at 85% 90%, rgba(168, 85, 247, 0.06) 0%, transparent 50%),
        linear-gradient(rgba(255,255,255,0.015) 1px, transparent 1px),
        linear-gradient(90deg, rgba(255,255,255,0.015) 1px, transparent 1px);
      background-size: 100% 100%, 100% 100%, 40px 40px, 40px 40px;
    }

    .slide-active {
      display: flex !important;
      animation: slideUpFade 0.45s cubic-bezier(0.16, 1, 0.3, 1) forwards;
    }
    .slide-hidden {
      display: none !important;
    }
    .glass-card {
      background: rgba(14, 22, 38, 0.85);
      backdrop-filter: blur(16px);
      border: 1px solid rgba(255, 255, 255, 0.07);
    }
    .glass-card-hover {
      transition: all 0.3s cubic-bezier(0.16, 1, 0.3, 1);
    }
    .glass-card-hover:hover {
      transform: translateY(-4px);
      border-color: rgba(0, 242, 254, 0.4);
      box-shadow: 0 12px 30px rgba(0, 242, 254, 0.15);
    }

    /* Staggered entrance for items inside an active slide */
    .slide-active .anim-1 { animation: slideUpFade 0.35s ease-out 0.05s both; }
    .slide-active .anim-2 { animation: slideUpFade 0.4s ease-out 0.12s both; }
    .slide-active .anim-3 { animation: slideUpFade 0.45s ease-out 0.20s both; }
    .slide-active .anim-4 { animation: slideUpFade 0.5s ease-out 0.28s both; }

    .glow-cyan { text-shadow: 0 0 14px rgba(0, 242, 254, 0.6); }
    .glow-purple { text-shadow: 0 0 14px rgba(168, 85, 247, 0.6); }
    .glow-amber { text-shadow: 0 0 14px rgba(245, 158, 11, 0.6); }

    /* Custom scrollbar */
    ::-webkit-scrollbar { width: 5px; height: 5px; }
    ::-webkit-scrollbar-track { background: #070B14; }
    ::-webkit-scrollbar-thumb { background: #1E293B; border-radius: 3px; }
    ::-webkit-scrollbar-thumb:hover { background: #00F2FE; }
  </style>
</head>
<body class="text-slate-100 font-sans antialiased select-none min-h-screen flex flex-col justify-between overflow-x-hidden">

  <!-- TOP APP BAR / CONTROLS -->
  <header class="w-full glass-card border-b border-slate-800/80 px-4 md:px-8 py-3 flex items-center justify-between sticky top-0 z-50">
    <!-- Brand -->
    <div class="flex items-center gap-3">
      <div class="w-3 h-3 rounded-full bg-[#00F2FE] shadow-[0_0_12px_#00F2FE] animate-ping"></div>
      <span class="font-black tracking-wider text-xl text-white">PREP<span class="text-[#00F2FE]">404</span></span>
      <span class="text-[10px] uppercase tracking-widest px-2.5 py-0.5 rounded-full bg-cyan-950/80 text-cyan-300 border border-cyan-500/40 hidden sm:inline font-bold">
        Failure Not Found
      </span>
    </div>

    <!-- Center Slide Indicator & Progress -->
    <div class="flex items-center gap-4">
      <div class="flex items-center gap-2 text-xs font-mono text-slate-400">
        <span id="currentSlideNum" class="text-cyan-400 font-black text-sm">01</span>
        <span>/</span>
        <span id="totalSlideNum" class="text-slate-500">14</span>
      </div>
      <div class="w-28 md:w-56 h-1.5 bg-slate-800 rounded-full overflow-hidden">
        <div id="progressBar" class="h-full bg-gradient-to-r from-cyan-400 via-blue-500 to-purple-500 w-[7.14%] transition-all duration-300"></div>
      </div>
    </div>

    <!-- Right Controls -->
    <div class="flex items-center gap-2">
      <!-- Sound toggle -->
      <button onclick="toggleSound()" id="soundBtn" class="p-2 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300 transition text-xs flex items-center gap-1" title="Toggle Sound FX">
        <span id="soundIcon">🔊</span>
      </button>
      <!-- Autoplay -->
      <button onclick="toggleAutoplay()" id="autoplayBtn" class="px-3 py-1.5 text-xs font-semibold rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300 border border-slate-700 transition flex items-center gap-1.5">
        <svg class="w-3.5 h-3.5 text-emerald-400" fill="currentColor" viewBox="0 0 20 20"><path d="M4 4l12 6-12 6V4z"/></svg>
        <span id="autoplayText">Auto</span>
      </button>
      <!-- Nav Arrows -->
      <button onclick="prevSlide()" class="p-2 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300 transition">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/></svg>
      </button>
      <button onclick="nextSlide()" class="p-2 rounded-lg bg-cyan-500/20 hover:bg-cyan-500/30 text-cyan-300 border border-cyan-500/40 transition">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7"/></svg>
      </button>
      <!-- Fullscreen -->
      <button onclick="toggleFullscreen()" class="p-2 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300 transition hidden sm:inline" title="Fullscreen (F)">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 8V4m0 0h4M4 4l5 5m11-5h-4m4 0v4m0-4l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4"/></svg>
      </button>
    </div>
  </header>

  <!-- MAIN SLIDES VIEWPORT -->
  <main class="flex-1 w-full max-w-6xl mx-auto p-4 md:p-6 flex items-center justify-center">

    <!-- ============================================== -->
    <!-- SLIDE 1: HERO & IMMEDIATE NOV 10 SPRINT -->
    <!-- ============================================== -->
    <section id="slide-1" class="slide slide-active flex-col lg:flex-row items-center gap-8 w-full">
      <div class="lg:w-1/2 space-y-5">
        <div class="anim-1 inline-flex items-center gap-2 px-3 py-1 rounded-full bg-cyan-950/70 border border-cyan-500/40 text-cyan-300 text-xs font-bold">
          <span class="w-2 h-2 rounded-full bg-cyan-400 animate-ping"></span>
          ERROR 404 OVERRIDDEN • NEXT-GEN EDTECH
        </div>

        <h1 class="anim-2 text-4xl sm:text-6xl font-black text-white leading-tight tracking-tight">
          PREP<span class="text-[#00F2FE]">404</span>
          <span class="block text-2xl sm:text-3xl font-extrabold text-transparent bg-clip-text bg-gradient-to-r from-cyan-400 via-blue-400 to-purple-400 mt-1">
            FAILURE NOT FOUND.
          </span>
        </h1>

        <p class="anim-3 text-slate-300 text-sm sm:text-base leading-relaxed">
          The first adaptive AI exam ecosystem that eliminates failure through backward-mapped daily timelines, 8:00 PM live ranked arenas, and 8 domain-fine-tuned AI models.
        </p>

        <!-- Flagship Sprint Box with All 7 Private Universities -->
        <div class="anim-4 glass-card p-4 rounded-2xl border-2 border-cyan-500/50 space-y-3">
          <div class="flex items-center justify-between">
            <span class="text-xs uppercase font-extrabold text-amber-400 tracking-wider flex items-center gap-2">
              <span class="w-2 h-2 rounded-full bg-amber-400 animate-pulse"></span>
              PRIORITY 1 TARGET: NOV 10, 2026 SPRINT
            </span>
            <span class="text-xs font-mono font-bold text-cyan-300 bg-cyan-950 px-2 py-0.5 rounded border border-cyan-800">
              7 TOP PRIVATE UNIS
            </span>
          </div>

          <!-- All 7 University Badges with live click effect -->
          <div class="flex flex-wrap gap-1.5" id="heroUniBadges">
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">BRAC</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">EWU</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">NSU</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">AIUB</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">IUB</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">UIU</span>
            <span class="px-2.5 py-1 rounded-lg bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold shadow-[0_0_8px_rgba(0,242,254,0.2)]">AUST</span>
          </div>

          <!-- Live Countdown Timer -->
          <div class="grid grid-cols-4 gap-2 text-center pt-1" id="countdownGrid">
            <div class="bg-slate-900/90 p-2 rounded-xl border border-slate-800">
              <div id="cd-days" class="text-xl font-black text-cyan-300 font-mono">07</div>
              <div class="text-[9px] uppercase tracking-wider text-slate-400">Days</div>
            </div>
            <div class="bg-slate-900/90 p-2 rounded-xl border border-slate-800">
              <div id="cd-hours" class="text-xl font-black text-white font-mono">14</div>
              <div class="text-[9px] uppercase tracking-wider text-slate-400">Hours</div>
            </div>
            <div class="bg-slate-900/90 p-2 rounded-xl border border-slate-800">
              <div id="cd-mins" class="text-xl font-black text-white font-mono">42</div>
              <div class="text-[9px] uppercase tracking-wider text-slate-400">Minutes</div>
            </div>
            <div class="bg-slate-900/90 p-2 rounded-xl border border-slate-800">
              <div id="cd-secs" class="text-xl font-black text-purple-400 font-mono">18</div>
              <div class="text-[9px] uppercase tracking-wider text-slate-400">Seconds</div>
            </div>
          </div>
        </div>

        <div class="flex flex-wrap gap-3">
          <button onclick="nextSlide(); playFx('click');" class="px-6 py-2.5 rounded-xl bg-gradient-to-r from-cyan-400 to-blue-500 hover:from-cyan-300 hover:to-blue-400 text-slate-950 font-black text-xs shadow-[0_0_20px_rgba(0,242,254,0.4)] transition flex items-center gap-2">
            <span>START PRESENTATION</span>
            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M14 5l7 7m0 0l-7 7m7-7H3"/></svg>
          </button>
          <a href="./PREP404_Pitch_Deck.pptx" download class="px-4 py-2.5 rounded-xl glass-card hover:bg-slate-800 text-slate-200 text-xs font-bold border border-slate-700 transition flex items-center gap-1.5">
            <svg class="w-4 h-4 text-purple-400" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M3 17a1 1 0 011-1h12a1 1 0 110 2H4a1 1 0 01-1-1zm3.293-7.707a1 1 0 011.414 0L9 10.586V3a1 1 0 112 0v7.586l1.293-1.293a1 1 0 111.414 1.414l-3 3a1 1 0 01-1.414 0l-3-3a1 1 0 010-1.414z" clip-rule="evenodd"/></svg>
            <span>Download PowerPoint (.pptx)</span>
          </a>
        </div>
      </div>

      <div class="lg:w-1/2 flex justify-center">
        <div class="relative w-full max-w-md rounded-2xl overflow-hidden shadow-[0_0_40px_rgba(0,242,254,0.25)] border border-cyan-500/40 group">
          <img src="data:image/jpeg;base64,${imgHeroB64}" alt="PREP404 Platform" class="w-full h-auto object-cover transform group-hover:scale-105 transition duration-700">
          <div class="absolute inset-0 bg-gradient-to-t from-[#050811] via-transparent to-transparent opacity-70"></div>
          <div class="absolute bottom-3 left-3 right-3 p-3 glass-card rounded-xl border border-white/10 text-xs flex items-center justify-between">
            <span class="text-cyan-300 font-bold flex items-center gap-1.5">
              <span class="w-2 h-2 rounded-full bg-cyan-400 animate-ping"></span>
              Deterministic Exam Prep Engine
            </span>
            <span class="text-slate-400 font-mono text-[10px]">Active Sprint</span>
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 2: THE PROBLEM (METRICS OVER TEXT) -->
    <!-- ============================================== -->
    <section id="slide-2" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-rose-400 px-3 py-1 rounded-full bg-rose-950/60 border border-rose-500/30">THE ROOT PROBLEM</span>
        <h2 class="text-3xl font-black text-white">THE 404 CRISIS IN EXAM PREPARATION</h2>
        <p class="text-slate-400 text-xs">92% of examinees fail due to structural blindspots, not lack of intelligence.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-3 gap-5 mt-2">
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-rose-500">
          <div class="text-4xl font-black text-rose-400 font-mono mb-2">0x</div>
          <h3 class="text-base font-bold text-white mb-1">Static Deadlines</h3>
          <p class="text-xs text-slate-400 mb-3">Exam date is rigid (Nov 10), but offline schedules never auto-adjust when you fall behind.</p>
          <div class="p-2.5 rounded-lg bg-rose-950/40 border border-rose-500/30 text-[11px] text-rose-300 font-semibold">
            Result: Fatal last-week panic
          </div>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-amber-500">
          <div class="text-4xl font-black text-amber-400 font-mono mb-2">-18%</div>
          <h3 class="text-base font-bold text-white mb-1">Negative Penalties</h3>
          <p class="text-xs text-slate-400 mb-3">Isolated drills hide negative marking decay. Reckless guessing destroys official cutoffs.</p>
          <div class="p-2.5 rounded-lg bg-amber-950/40 border border-amber-500/30 text-[11px] text-amber-300 font-semibold">
            Result: Score eroded by guessing
          </div>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-cyan-500">
          <div class="text-4xl font-black text-cyan-400 font-mono mb-2">94%</div>
          <h3 class="text-base font-bold text-white mb-1">Generic AI Fails</h3>
          <p class="text-xs text-slate-400 mb-3">Standard LLMs hallucinate localized syllabi and fail to detect admission trap choices.</p>
          <div class="p-2.5 rounded-lg bg-cyan-950/40 border border-cyan-500/30 text-[11px] text-cyan-300 font-semibold">
            Result: Zero localized precision
          </div>
        </div>
      </div>

      <div class="glass-card p-3.5 rounded-xl border border-slate-800 text-xs text-slate-300 flex items-center justify-between">
        <span class="text-cyan-400 font-bold">The PREP404 Thesis:</span>
        <span class="text-slate-300">Predict the error. Map the concept gap. Remediate with micro-drills. <strong class="text-white">Failure is eradicated.</strong></span>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 3: THE SOLUTION (3 CORE PILLARS) -->
    <!-- ============================================== -->
    <section id="slide-3" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-emerald-400 px-3 py-1 rounded-full bg-emerald-950/60 border border-emerald-500/30">THE SOLUTION</span>
        <h2 class="text-3xl font-black text-white">THE DETERMINISTIC MASTERY ENGINE</h2>
        <p class="text-slate-400 text-xs">Three synchronized pillars working in a continuous closed loop.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-3 gap-5">
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-cyan-400 relative">
          <div class="text-3xl font-black text-cyan-400 mb-2">01</div>
          <h3 class="text-base font-bold text-white mb-1">Dynamic Deadline Timeline</h3>
          <div class="text-[10px] font-mono font-bold text-cyan-400 mb-2">SELF-HEALING PACING</div>
          <ul class="text-xs text-slate-400 space-y-1.5">
            <li>• Backward-mapped from exam date</li>
            <li>• Auto-recalibrates when a session is missed</li>
            <li>• Distinct daily task quotas per user</li>
          </ul>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-purple-400 relative">
          <div class="text-3xl font-black text-purple-400 mb-2">02</div>
          <h3 class="text-base font-bold text-white mb-1">The Daily Ranked Arena</h3>
          <div class="text-[10px] font-mono font-bold text-purple-400 mb-2">8:00 PM SYNCHRONOUS MOCK</div>
          <ul class="text-xs text-slate-400 space-y-1.5">
            <li>• Real-time nationwide leaderboards</li>
            <li>• Speed vs. accuracy telemetry matrix</li>
            <li>• Negative marking penalty meter</li>
          </ul>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-emerald-400 relative">
          <div class="text-3xl font-black text-emerald-400 mb-2">03</div>
          <h3 class="text-base font-bold text-white mb-1">8 Specialized Sector AIs</h3>
          <div class="text-[10px] font-mono font-bold text-emerald-400 mb-2">FINE-TUNED DOMAIN MODELS</div>
          <ul class="text-xs text-slate-400 space-y-1.5">
            <li>• Dedicated localized RAG databases</li>
            <li>• 15-year past question archives</li>
            <li>• Cognitive Error Autopsy & 3-drill fix</li>
          </ul>
        </div>
      </div>

      <!-- Closed-Loop Interactive Bar -->
      <div class="glass-card p-4 rounded-xl border border-cyan-500/30 flex flex-wrap items-center justify-between text-xs font-semibold text-slate-300">
        <span class="text-cyan-400">Target Date Input</span> →
        <span class="text-blue-400">Diagnostic Audit</span> →
        <span class="text-purple-400">Dynamic Daily Roadmap</span> →
        <span class="text-amber-400">8 PM Ranked Arena</span> →
        <span class="text-emerald-400">AI Error Autopsy</span> →
        <span class="text-white font-black bg-cyan-950 px-2.5 py-1 rounded border border-cyan-500/40">Zero Failure</span>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 4: PILLAR 1: INTERACTIVE TIMELINE SCRUBBER -->
    <!-- ============================================== -->
    <section id="slide-4" class="slide slide-hidden flex-col lg:flex-row items-center gap-8 w-full">
      <div class="lg:w-1/2 space-y-4">
        <span class="text-[10px] uppercase font-black tracking-widest text-cyan-400 px-3 py-1 rounded-full bg-cyan-950/60 border border-cyan-500/30">PILLAR 1</span>
        <h2 class="text-3xl font-black text-white">DEADLINE-ENGINEERED TIMELINES</h2>
        <p class="text-slate-300 text-xs leading-relaxed">
          The engine sets the exam date as the anchor and maps backwards, recalibrating nightly based on actual performance velocity.
        </p>

        <!-- Interactive Timeline Scrubber -->
        <div class="glass-card p-4 rounded-2xl border border-cyan-500/40 space-y-3">
          <div class="flex items-center justify-between text-xs">
            <span class="font-bold text-cyan-400 uppercase">Interactive Timeline Scrubber</span>
            <span id="activeTimelineLabel" class="font-mono text-[11px] text-amber-300 bg-amber-950/60 px-2 py-0.5 rounded border border-amber-500/30">7-Day Sprint (Nov 10)</span>
          </div>

          <!-- Buttons -->
          <div class="grid grid-cols-3 gap-2">
            <button onclick="setTimelineMode(7); playFx('click');" id="tBtn-7" class="py-1.5 rounded-lg text-xs font-black bg-cyan-500 text-slate-950 transition">7-Day Sprint</button>
            <button onclick="setTimelineMode(30); playFx('click');" id="tBtn-30" class="py-1.5 rounded-lg text-xs font-semibold bg-slate-800 text-slate-300 hover:bg-slate-700 transition">30-Day Crash</button>
            <button onclick="setTimelineMode(180); playFx('click');" id="tBtn-180" class="py-1.5 rounded-lg text-xs font-semibold bg-slate-800 text-slate-300 hover:bg-slate-700 transition">HSC 2027 Path</button>
          </div>

          <!-- Visual Progress Stage Bars with Animation -->
          <div class="space-y-2 pt-2 border-t border-slate-800/80 text-xs" id="timelineBarContainer">
            <div>
              <div class="flex justify-between text-[11px] mb-1">
                <span class="text-cyan-300 font-semibold" id="p1-label">Phase 1: Math & English Baseline Fix</span>
                <span class="font-mono text-slate-400" id="p1-time">Days 1 - 2</span>
              </div>
              <div class="h-2 rounded-full bg-slate-800 overflow-hidden">
                <div id="p1-bar" class="h-full bg-cyan-400 w-full transition-all duration-500"></div>
              </div>
            </div>
            <div>
              <div class="flex justify-between text-[11px] mb-1">
                <span class="text-blue-300 font-semibold" id="p2-label">Phase 2: BRAC, EWU, NSU Question Types</span>
                <span class="font-mono text-slate-400" id="p2-time">Days 3 - 4</span>
              </div>
              <div class="h-2 rounded-full bg-slate-800 overflow-hidden">
                <div id="p2-bar" class="h-full bg-blue-500 w-full transition-all duration-500"></div>
              </div>
            </div>
            <div>
              <div class="flex justify-between text-[11px] mb-1">
                <span class="text-purple-300 font-semibold" id="p3-label">Phase 3: Speed Drills & Negative Defense</span>
                <span class="font-mono text-slate-400" id="p3-time">Days 5 - 6</span>
              </div>
              <div class="h-2 rounded-full bg-slate-800 overflow-hidden">
                <div id="p3-bar" class="h-full bg-purple-500 w-full transition-all duration-500"></div>
              </div>
            </div>
            <div>
              <div class="flex justify-between text-[11px] mb-1">
                <span class="text-emerald-300 font-semibold" id="p4-label">Phase 4: Full Timed Mock & Calm Protocol</span>
                <span class="font-mono text-slate-400" id="p4-time">Day 7 (Nov 10)</span>
              </div>
              <div class="h-2 rounded-full bg-slate-800 overflow-hidden">
                <div id="p4-bar" class="h-full bg-emerald-400 w-full transition-all duration-500"></div>
              </div>
            </div>
          </div>
        </div>

        <div class="text-[11px] text-slate-400 flex items-center gap-2">
          <span class="text-cyan-400">⚡</span>
          <span><strong>Self-Healing:</strong> Missed hours are distributed evenly over remaining days—never dumped in one day.</span>
        </div>
      </div>

      <div class="lg:w-1/2">
        <div class="rounded-2xl overflow-hidden shadow-[0_0_30px_rgba(0,242,254,0.2)] border border-cyan-500/30">
          <img src="data:image/jpeg;base64,${imgTimelineB64}" alt="Timeline Roadmap" class="w-full h-auto object-cover">
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 5: PILLAR 2: DAILY RANKED ARENA SIMULATOR -->
    <!-- ============================================== -->
    <section id="slide-5" class="slide slide-hidden flex-col lg:flex-row items-center gap-8 w-full">
      <div class="lg:w-1/2 space-y-4">
        <span class="text-[10px] uppercase font-black tracking-widest text-purple-400 px-3 py-1 rounded-full bg-purple-950/60 border border-purple-500/30">PILLAR 2</span>
        <h2 class="text-3xl font-black text-white">THE ARENA: 8:00 PM LIVE RANKED MOCKS</h2>
        <p class="text-slate-300 text-xs leading-relaxed">
          Exams are won under pressure. The Arena simulates live national competition daily with synchronous testing and instant telemetry.
        </p>

        <!-- Interactive Arena Simulator Widget -->
        <div class="glass-card p-4 rounded-2xl border border-purple-500/40 space-y-3">
          <div class="flex items-center justify-between text-xs">
            <span class="font-bold text-purple-300 flex items-center gap-2">
              <span class="w-2 h-2 rounded-full bg-emerald-400 animate-ping"></span>
              LIVE ARENA TELEMETRY
            </span>
            <span class="text-[10px] font-mono text-slate-400">8:00 PM National Window</span>
          </div>

          <!-- Animated Metrics Cards -->
          <div class="grid grid-cols-3 gap-2 text-center">
            <div class="p-3 bg-slate-900/90 rounded-xl border border-slate-800">
              <div id="arenaRank" class="text-2xl font-black text-cyan-300 font-mono">#14</div>
              <div id="arenaPercentile" class="text-[10px] text-cyan-400 font-bold">98.4th Percentile</div>
            </div>
            <div class="p-3 bg-slate-900/90 rounded-xl border border-slate-800">
              <div id="arenaAccuracy" class="text-2xl font-black text-emerald-300 font-mono">89.2%</div>
              <div class="text-[10px] text-emerald-400 font-bold">Accuracy Rate</div>
            </div>
            <div class="p-3 bg-slate-900/90 rounded-xl border border-slate-800">
              <div id="arenaPenalty" class="text-2xl font-black text-rose-400 font-mono">-1.25</div>
              <div class="text-[10px] text-rose-400 font-bold">Guessing Penalty</div>
            </div>
          </div>

          <button onclick="runArenaSimulation(); playFx('score');" class="w-full py-2.5 rounded-xl bg-gradient-to-r from-purple-600 via-indigo-600 to-cyan-500 hover:brightness-110 text-white font-bold text-xs shadow-[0_0_20px_rgba(168,85,247,0.35)] transition flex items-center justify-center gap-2">
            <span>⚡ Run Live Arena Match Simulation</span>
          </button>
        </div>

        <div class="grid grid-cols-2 gap-2 text-[11px] text-slate-300">
          <div class="p-2.5 rounded-xl bg-slate-900/80 border border-slate-800">
            <strong class="text-purple-300">Speed vs. Accuracy:</strong> Differentiates rushed reading errors from deep concept voids.
          </div>
          <div class="p-2.5 rounded-xl bg-slate-900/80 border border-slate-800">
            <strong class="text-cyan-300">Predictive Cutoff (PRI):</strong> Continuous machine learning prediction of acceptance odds.
          </div>
        </div>
      </div>

      <div class="lg:w-1/2">
        <div class="rounded-2xl overflow-hidden shadow-[0_0_30px_rgba(168,85,247,0.25)] border border-purple-500/30">
          <img src="data:image/jpeg;base64,${imgArenaB64}" alt="Daily Ranked Arena" class="w-full h-auto object-cover">
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 6: PILLAR 3: 8 SECTOR AI BRAIN MATRIX -->
    <!-- ============================================== -->
    <section id="slide-6" class="slide slide-hidden flex-col gap-5 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-emerald-400 px-3 py-1 rounded-full bg-emerald-950/60 border border-emerald-500/30">PILLAR 3</span>
        <h2 class="text-3xl font-black text-white">8 DEDICATED DOMAIN AI MODELS</h2>
        <p class="text-slate-400 text-xs">Click any sector to inspect its fine-tuning weights and localized RAG corpus.</p>
      </div>

      <!-- 8 Sector Grid Tabs -->
      <div class="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
        <button onclick="selectDomainAI(0); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-cyan-400 bg-cyan-950/40 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-cyan-400">Priority 1</div>
          <div class="text-xs font-bold text-white">Private Uni AI</div>
          <div class="text-[10px] text-slate-400">7 Target Unis</div>
        </button>
        <button onclick="selectDomainAI(1); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-purple-400">Priority 2</div>
          <div class="text-xs font-bold text-white">Digital SAT AI</div>
          <div class="text-[10px] text-slate-400">Adaptive Routing</div>
        </button>
        <button onclick="selectDomainAI(2); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-emerald-400">Priority 3</div>
          <div class="text-xs font-bold text-white">HSC 2027 AI</div>
          <div class="text-[10px] text-slate-400">2-Year Board RAG</div>
        </button>
        <button onclick="selectDomainAI(3); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-blue-400">Priority 4</div>
          <div class="text-xs font-bold text-white">Public Uni AI</div>
          <div class="text-[10px] text-slate-400">DU, BUET, Medical</div>
        </button>
        <button onclick="selectDomainAI(4); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-amber-400">Priority 5</div>
          <div class="text-xs font-bold text-white">SSC Foundation</div>
          <div class="text-[10px] text-slate-400">HSC 2028 Bridge</div>
        </button>
        <button onclick="selectDomainAI(5); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-cyan-400">Priority 6</div>
          <div class="text-xs font-bold text-white">GRE & GMAT AI</div>
          <div class="text-[10px] text-slate-400">99th-Percentile</div>
        </button>
        <button onclick="selectDomainAI(6); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-purple-400">Priority 7</div>
          <div class="text-xs font-bold text-white">Govt Job Exam</div>
          <div class="text-[10px] text-slate-400">Bank AD, Primary</div>
        </button>
        <button onclick="selectDomainAI(7); playFx('click');" class="domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102">
          <div class="text-[9px] uppercase font-black text-emerald-400">Priority 8</div>
          <div class="text-xs font-bold text-white">BCS Preliminary</div>
          <div class="text-[10px] text-slate-400">200-Mark Marathon</div>
        </button>
      </div>

      <!-- Domain Inspector Box -->
      <div class="glass-card p-5 rounded-2xl border border-cyan-500/40 grid grid-cols-1 md:grid-cols-3 gap-4" id="aiInspector">
        <div>
          <span id="inspectBadge" class="text-[9px] font-mono px-2 py-0.5 rounded bg-cyan-950 text-cyan-300 border border-cyan-800 uppercase">PRIORITY 1: FLAGSHIP</span>
          <h3 id="inspectTitle" class="text-lg font-black text-white mt-2">Private University Admission AI</h3>
          <p id="inspectDesc" class="text-xs text-slate-300 mt-1 leading-relaxed">
            Optimized for BRAC, EWU, NSU, AIUB, IUB, UIU, and AUST. Specializes in rapid no-calculator mental math, algebraic shortcuts, grammar trap distractors, and AUST engineering physics/math modules.
          </p>
        </div>

        <div>
          <div class="text-[10px] font-bold text-slate-400 uppercase tracking-wider mb-2">Ingested Corpus & Training</div>
          <ul id="inspectCorpus" class="text-xs text-slate-300 space-y-1">
            <li>• 15 Years of Past Admission Tests (All 7 Unis)</li>
            <li>• SAT Math Level 1 / Algebra & Geometry</li>
            <li>• High-Frequency Vocabulary & Sentence Completion</li>
            <li>• AUST Engineering Mathematics Modules</li>
          </ul>
        </div>

        <div>
          <div class="text-[10px] font-bold text-slate-400 uppercase tracking-wider mb-2">Cognitive Error Autopsy</div>
          <div id="inspectTrap" class="p-3 bg-slate-900/90 rounded-xl border border-slate-800 text-xs text-slate-300">
            <strong class="text-cyan-400">Trap Recognition:</strong> Catches common distractors such as misinterpreting "except/least" in reading passages or quadratic sign flips under time pressure.
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 7: PRIORITY 1: PRIVATE UNIS (INTERACTIVE HUB) -->
    <!-- ============================================== -->
    <section id="slide-7" class="slide slide-hidden flex-col gap-5 w-full">
      <div class="space-y-1">
        <div class="flex items-center justify-between">
          <span class="text-[10px] uppercase font-black tracking-widest text-cyan-400 px-3 py-1 rounded-full bg-cyan-950/60 border border-cyan-500/30">FLAGSHIP SPRINT</span>
          <span class="text-xs font-mono font-bold text-amber-400 bg-amber-950/60 px-2.5 py-0.5 rounded border border-amber-500/40">DEADLINE: NOV 10, 2026</span>
        </div>
        <h2 class="text-3xl font-black text-white">PRIORITY 1: PRIVATE UNIVERSITY ADMISSION</h2>
        <p class="text-slate-400 text-xs">Click any of the 7 universities below to view customized syllabus weight and negative marking rule.</p>
      </div>

      <!-- Interactive 7 University Badges Bar -->
      <div class="grid grid-cols-7 gap-2" id="uniSelectorGrid">
        <button onclick="selectPrivateUni('BRAC'); playFx('click');" class="uni-pill p-2 rounded-xl bg-cyan-500 text-slate-950 font-black text-xs text-center shadow-[0_0_12px_#00F2FE] transition">BRAC</button>
        <button onclick="selectPrivateUni('EWU'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">EWU</button>
        <button onclick="selectPrivateUni('NSU'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">NSU</button>
        <button onclick="selectPrivateUni('AIUB'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">AIUB</button>
        <button onclick="selectPrivateUni('IUB'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">IUB</button>
        <button onclick="selectPrivateUni('UIU'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">UIU</button>
        <button onclick="selectPrivateUni('AUST'); playFx('click');" class="uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition">AUST</button>
      </div>

      <!-- Dynamic University Profile Card -->
      <div class="glass-card p-5 rounded-2xl border-2 border-cyan-500/50 grid grid-cols-1 md:grid-cols-3 gap-5" id="uniDetailCard">
        <div>
          <span id="uniBadgeCode" class="text-[10px] font-mono px-2.5 py-0.5 rounded bg-cyan-950 text-cyan-300 border border-cyan-700 font-bold">BRAC UNIVERSITY</span>
          <h3 id="uniNameTitle" class="text-xl font-black text-white mt-2">BRAC University Admission Track</h3>
          <p id="uniSummary" class="text-xs text-slate-300 mt-2 leading-relaxed">
            High-competition admission exam emphasizing English proficiency, critical reading, and quantitative aptitude. Strict time pacing with 100 questions in 90 minutes.
          </p>
        </div>

        <div class="space-y-2">
          <div class="text-[10px] font-bold text-slate-400 uppercase tracking-wider">Exam Composition & Weights</div>
          <div class="space-y-1.5 text-xs" id="uniWeights">
            <div class="flex justify-between text-slate-300"><span>English (Grammar & Reading)</span><span class="font-bold text-cyan-300">40%</span></div>
            <div class="flex justify-between text-slate-300"><span>Quantitative Aptitude</span><span class="font-bold text-blue-300">40%</span></div>
            <div class="flex justify-between text-slate-300"><span>General Knowledge & Logic</span><span class="font-bold text-purple-300">20%</span></div>
          </div>
        </div>

        <div class="space-y-2">
          <div class="text-[10px] font-bold text-slate-400 uppercase tracking-wider">PREP404 7-Day Sprint Strategy</div>
          <div id="uniSprintStrategy" class="p-3 bg-slate-900/90 rounded-xl border border-slate-800 text-xs text-slate-300 space-y-1">
            <div>• <strong class="text-cyan-400">No-Calc Math Drills:</strong> Mental tricks for ratios and percentages.</div>
            <div>• <strong class="text-purple-400">Grammar Rules:</strong> Subject-verb agreement & pronoun traps.</div>
            <div>• <strong class="text-emerald-400">Daily 8 PM Mock:</strong> Live predictive cutoff benchmark.</div>
          </div>
        </div>
      </div>

      <!-- Quick 3 Stat Pills -->
      <div class="grid grid-cols-3 gap-3 text-center text-xs">
        <div class="glass-card p-3 rounded-xl border border-slate-800">
          <span class="text-slate-400 text-[10px] block">Immediate Goal</span>
          <strong class="text-white text-sm">Nov 10, 2026 Readiness</strong>
        </div>
        <div class="glass-card p-3 rounded-xl border border-slate-800">
          <span class="text-slate-400 text-[10px] block">Curriculum Depth</span>
          <strong class="text-cyan-300 text-sm">All 7 Top Private Unis</strong>
        </div>
        <div class="glass-card p-3 rounded-xl border border-slate-800">
          <span class="text-slate-400 text-[10px] block">Guarantee</span>
          <strong class="text-emerald-300 text-sm">Cutoff Calibrated</strong>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 8: PRIORITY 2: SAT & ENGLISH MEDIUM -->
    <!-- ============================================== -->
    <section id="slide-8" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-purple-400 px-3 py-1 rounded-full bg-purple-950/60 border border-purple-500/30">GLOBAL & NATIONAL</span>
        <h2 class="text-3xl font-black text-white">PRIORITY 2: SAT & ENGLISH MEDIUM TRACK</h2>
        <p class="text-slate-400 text-xs">Digital SAT Adaptive Engine + Cambridge & Edexcel O/A Levels + National English Version.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-3 gap-5 mt-1">
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-purple-400">
          <div class="text-xs font-mono font-bold text-purple-400 mb-2">COLLEGEBOARD SIMULATION</div>
          <h3 class="text-base font-bold text-white mb-2">Adaptive Module 1 & 2 Routing</h3>
          <p class="text-xs text-slate-400 leading-relaxed mb-4">
            Accurately replicates multi-stage adaptive difficulty: student performance on Module 1 dynamically routes them to the higher-scoring Module 2 branch.
          </p>
          <div class="p-2 rounded-lg bg-purple-950/40 text-[11px] text-purple-300 font-semibold">
            Target: 1500+ Scoring Pacing
          </div>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-cyan-400">
          <div class="text-xs font-mono font-bold text-cyan-400 mb-2">DESMOS & RHETORIC</div>
          <h3 class="text-base font-bold text-white mb-2">Reading, Writing & Math</h3>
          <p class="text-xs text-slate-400 leading-relaxed mb-4">
            Advanced Algebra, Geometry, Trigonometry with built-in Desmos graphing calculator optimization hacks and rhetorical context vocabulary drills.
          </p>
          <div class="p-2 rounded-lg bg-cyan-950/40 text-[11px] text-cyan-300 font-semibold">
            Speed: Under 60s per Math item
          </div>
        </div>

        <div class="glass-card glass-card-hover p-6 rounded-2xl border-t-2 border-t-emerald-400">
          <div class="text-xs font-mono font-bold text-emerald-400 mb-2">O/A LEVEL & ENGLISH VERSION</div>
          <h3 class="text-base font-bold text-white mb-2">Cambridge & Edexcel Bridge</h3>
          <p class="text-xs text-slate-400 leading-relaxed mb-4">
            Aligned for English Medium and English Version candidates targeting Ivy League, US/UK scholarships, and top domestic seats.
          </p>
          <div class="p-2 rounded-lg bg-emerald-950/40 text-[11px] text-emerald-300 font-semibold">
            High-Ticket Student Acquisition
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 9: PRIORITIES 3 & 4: HSC 2027 & PUBLIC UNIS -->
    <!-- ============================================== -->
    <section id="slide-9" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-emerald-400 px-3 py-1 rounded-full bg-emerald-950/60 border border-emerald-500/30">MASS PIPELINE</span>
        <h2 class="text-3xl font-black text-white">PRIORITIES 3 & 4: HSC 2027 & PUBLIC UNIVERSITIES</h2>
        <p class="text-slate-400 text-xs">The largest cohort in Bangladesh: 2-year board prep transitioning to admission war rooms.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-2 gap-5 mt-1">
        <!-- Priority 3: HSC 2027 -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-emerald-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-emerald-400">PRIORITY 3</span>
            <span class="text-[10px] bg-emerald-950 px-2 py-0.5 rounded text-emerald-300 border border-emerald-800">2-Year Program</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">HSC Preparation (Batch 2027)</h3>
          <p class="text-xs text-slate-400 mb-4">Complete longitudinal mastery across Physics, Chemistry, Higher Math, Biology, ICT, Accounting, Bangla & English.</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div class="flex items-start gap-2">
              <span class="text-emerald-400">✓</span>
              <span><strong>Chapter MCQ Mastery:</strong> 15-year past board question database + test paper trends.</span>
            </div>
            <div class="flex items-start gap-2">
              <span class="text-emerald-400">✓</span>
              <span><strong>GPA 5.0 Guarantee:</strong> Resolves misconceptions before college final exams.</span>
            </div>
          </div>
        </div>

        <!-- Priority 4: Public Uni -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-blue-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-blue-400">PRIORITY 4</span>
            <span class="text-[10px] bg-blue-950 px-2 py-0.5 rounded text-blue-300 border border-blue-800">Admission War Room</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">Public University Admissions</h3>
          <p class="text-xs text-slate-400 mb-4">Dhaka University (Ka, Kha, Ga, IBA), Medical (MBBS/BDS), BUET/CKRUET Engineering, GST Cluster.</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div class="flex items-start gap-2">
              <span class="text-blue-400">✓</span>
              <span><strong>Negative Marking Defense (-0.25):</strong> Rigorous cut-off threshold conditioning.</span>
            </div>
            <div class="flex items-start gap-2">
              <span class="text-blue-400">✓</span>
              <span><strong>Unit-Specific AI:</strong> 25-year question trends and rapid 45-second elimination hacks.</span>
            </div>
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 10: PRIORITIES 5 & 6: SSC (HSC 2028) & GRE/GMAT -->
    <!-- ============================================== -->
    <section id="slide-10" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-amber-400 px-3 py-1 rounded-full bg-amber-950/60 border border-amber-500/30">FOUNDATION & GLOBAL</span>
        <h2 class="text-3xl font-black text-white">PRIORITIES 5 & 6: SSC BATCH & GLOBAL GRAD</h2>
        <p class="text-slate-400 text-xs">Secondary school conceptual bridging and elite postgraduate admissions.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-2 gap-5 mt-1">
        <!-- Priority 5: SSC Batch -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-amber-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-amber-400">PRIORITY 5</span>
            <span class="text-[10px] bg-amber-950 px-2 py-0.5 rounded text-amber-300 border border-amber-800">HSC 2028 Transition</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">SSC Batch (Future HSC 2028)</h3>
          <p class="text-xs text-slate-400 mb-4">Securing GPA 5.0 while bridging middle-school concepts to high-school college rigor.</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div>• <strong class="text-amber-300">Elite College Screenings:</strong> Dedicated modules for Notre Dame (NDC), Holy Cross, and St. Joseph entrance tests.</div>
            <div>• <strong class="text-white">Concept Scaffolding:</strong> Prevents learning deficits in General & Higher Math before college.</div>
          </div>
        </div>

        <!-- Priority 6: GRE & GMAT -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-cyan-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-cyan-400">PRIORITY 6</span>
            <span class="text-[10px] bg-cyan-950 px-2 py-0.5 rounded text-cyan-300 border border-cyan-800">Global Graduate</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">GRE & GMAT Global Admissions</h3>
          <p class="text-xs text-slate-400 mb-4">Targeting top US, European, and Asian graduate programs (MS, PhD, MBA).</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div>• <strong class="text-cyan-300">ETS GRE General:</strong> Quantitative Reasoning, Verbal Reasoning, Analytical Writing.</div>
            <div>• <strong class="text-white">GMAT Focus Edition:</strong> Multi-source Data Insights & 99th-percentile trap option elimination.</div>
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 11: PRIORITIES 7 & 8: GOVT JOBS & BCS -->
    <!-- ============================================== -->
    <section id="slide-11" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-purple-400 px-3 py-1 rounded-full bg-purple-950/60 border border-purple-500/30">PUBLIC SERVICE CAREERS</span>
        <h2 class="text-3xl font-black text-white">PRIORITIES 7 & 8: GOVT JOBS & BCS PRELIMINARY</h2>
        <p class="text-slate-400 text-xs">High-volume recruitment testing: Bank AD and the 200-Mark BCS Gateway.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-2 gap-5 mt-1">
        <!-- Priority 7: Govt Job Exams -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-purple-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-purple-400">PRIORITY 7</span>
            <span class="text-[10px] bg-purple-950 px-2 py-0.5 rounded text-purple-300 border border-purple-800">Job Circular Sprints</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">Government Job Recruitment</h3>
          <p class="text-xs text-slate-400 mb-4">Bangladesh Bank AD, Combined 8-9 Bank Officer, Primary Assistant Teacher, NTRCA, Non-Cadre.</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div>• <strong class="text-purple-300">50,000+ Categorized MCQs:</strong> Automated daily Bangladesh & global current affairs feeds.</div>
            <div>• <strong class="text-white">Mental Math Hacks:</strong> Fast arithmetic shortcuts without scratch paper under extreme time limits.</div>
          </div>
        </div>

        <!-- Priority 8: BCS Preliminary -->
        <div class="glass-card glass-card-hover p-6 rounded-2xl border-l-4 border-l-emerald-500">
          <div class="flex items-center justify-between mb-2">
            <span class="text-xs font-mono font-bold text-emerald-400">PRIORITY 8</span>
            <span class="text-[10px] bg-emerald-950 px-2 py-0.5 rounded text-emerald-300 border border-emerald-800">Cadre Gateway</span>
          </div>
          <h3 class="text-lg font-black text-white mb-2">BCS Preliminary (200 Marks)</h3>
          <p class="text-xs text-slate-400 mb-4">The ultimate 10-subject recruitment examination in Bangladesh.</p>
          <div class="space-y-2 text-xs text-slate-300">
            <div>• <strong class="text-emerald-300">10-Subject RAG:</strong> Bangla, English, BD Affairs, Int. Affairs, Science, ICT, Math, Ethics.</div>
            <div>• <strong class="text-white">-0.50 Penalty Defense:</strong> Trains candidates to reach the safe 120-130 mark threshold while avoiding fatal deductions.</div>
          </div>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 12: USER JOURNEY (5 STAGES) -->
    <!-- ============================================== -->
    <section id="slide-12" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-cyan-400 px-3 py-1 rounded-full bg-cyan-950/60 border border-cyan-500/30">STUDENT JOURNEY</span>
        <h2 class="text-3xl font-black text-white">THE 5-STAGE CLOSED LOOP</h2>
        <p class="text-slate-400 text-xs">How an examinee transforms from chaotic self-study to test-day readiness.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-5 gap-3.5 mt-2">
        <div class="glass-card glass-card-hover p-4 rounded-2xl border-t-2 border-t-cyan-400 flex flex-col justify-between">
          <div>
            <div class="text-2xl font-black text-cyan-400 font-mono mb-1">01</div>
            <div class="text-[10px] font-bold text-cyan-400 uppercase mb-2">ANCHOR</div>
            <h3 class="text-xs font-bold text-white mb-1">Target Date</h3>
            <p class="text-[11px] text-slate-400">Selects track & inputs target date (e.g. Nov 10, 2026).</p>
          </div>
        </div>

        <div class="glass-card glass-card-hover p-4 rounded-2xl border-t-2 border-t-blue-400 flex flex-col justify-between">
          <div>
            <div class="text-2xl font-black text-blue-400 font-mono mb-1">02</div>
            <div class="text-[10px] font-bold text-blue-400 uppercase mb-2">AUDIT</div>
            <h3 class="text-xs font-bold text-white mb-1">Diagnostic Test</h3>
            <p class="text-[11px] text-slate-400">30-min baseline assessment maps concept voids.</p>
          </div>
        </div>

        <div class="glass-card glass-card-hover p-4 rounded-2xl border-t-2 border-t-purple-400 flex flex-col justify-between">
          <div>
            <div class="text-2xl font-black text-purple-400 font-mono mb-1">03</div>
            <div class="text-[10px] font-bold text-purple-400 uppercase mb-2">SELF-HEALING</div>
            <h3 class="text-xs font-bold text-white mb-1">Dynamic Roadmap</h3>
            <p class="text-[11px] text-slate-400">Daily question quotas recalibrate nightly without overload.</p>
          </div>
        </div>

        <div class="glass-card glass-card-hover p-4 rounded-2xl border-t-2 border-t-amber-400 flex flex-col justify-between">
          <div>
            <div class="text-2xl font-black text-amber-400 font-mono mb-1">04</div>
            <div class="text-[10px] font-bold text-amber-400 uppercase mb-2">8:00 PM LIVE</div>
            <h3 class="text-xs font-bold text-white mb-1">The Daily Arena</h3>
            <p class="text-[11px] text-slate-400">Live timed competitive mock with national percentiles.</p>
          </div>
        </div>

        <div class="glass-card glass-card-hover p-4 rounded-2xl border-t-2 border-t-emerald-400 flex flex-col justify-between">
          <div>
            <div class="text-2xl font-black text-emerald-400 font-mono mb-1">05</div>
            <div class="text-[10px] font-bold text-emerald-400 uppercase mb-2">ZERO FAILURE</div>
            <h3 class="text-xs font-bold text-white mb-1">AI Error Autopsy</h3>
            <p class="text-[11px] text-slate-400">Deconstructs trap choices & assigns 3 micro-drills.</p>
          </div>
        </div>
      </div>

      <div class="p-3.5 rounded-xl bg-slate-900 border border-slate-800 text-xs text-slate-300 text-center">
        On Test Day: <strong class="text-white">Every possible mistake has already been made, analyzed, and permanently resolved.</strong>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 13: TECHNICAL MOAT -->
    <!-- ============================================== -->
    <section id="slide-13" class="slide slide-hidden flex-col gap-6 w-full">
      <div class="space-y-1">
        <span class="text-[10px] uppercase font-black tracking-widest text-emerald-400 px-3 py-1 rounded-full bg-emerald-950/60 border border-emerald-500/30">ENGINEERING MOAT</span>
        <h2 class="text-3xl font-black text-white">TECHNICAL ARCHITECTURE & INTEGRITY</h2>
        <p class="text-slate-400 text-xs">Architected for localized accuracy, extreme concurrency, and anti-cheat credibility.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mt-1">
        <div class="glass-card p-5 rounded-2xl border border-cyan-500/30">
          <div class="flex items-center justify-between mb-2">
            <h3 class="font-bold text-white text-sm">Fine-Tuned LLMs + Local RAG</h3>
            <span class="text-[9px] font-mono px-2 py-0.5 rounded bg-cyan-950 text-cyan-300 border border-cyan-800">AI Moat</span>
          </div>
          <p class="text-xs text-slate-400">
            Dedicated vector indices for NCTB textbooks, BPSC past questions, and CollegeBoard frameworks. Zero hallucinations on local exams.
          </p>
        </div>

        <div class="glass-card p-5 rounded-2xl border border-purple-500/30">
          <div class="flex items-center justify-between mb-2">
            <h3 class="font-bold text-white text-sm">Real-Time WebSocket Arena</h3>
            <span class="text-[9px] font-mono px-2 py-0.5 rounded bg-purple-950 text-purple-300 border border-purple-800">Concurrency</span>
          </div>
          <p class="text-xs text-slate-400">
            Distributed Redis cluster & WebSockets handling 100,000+ simultaneous test takers at 8:00 PM with sub-50ms rank telemetry.
          </p>
        </div>

        <div class="glass-card p-5 rounded-2xl border border-amber-500/30">
          <div class="flex items-center justify-between mb-2">
            <h3 class="font-bold text-white text-sm">Proctored Anti-Cheat Shield</h3>
            <span class="text-[9px] font-mono px-2 py-0.5 rounded bg-amber-950 text-amber-300 border border-amber-800">Trust Engine</span>
          </div>
          <p class="text-xs text-slate-400">
            Browser lock sandbox, tab-switch interception, device fingerprinting, and response-cadence anomaly AI preserve genuine rank prestige.
          </p>
        </div>

        <div class="glass-card p-5 rounded-2xl border border-emerald-500/30">
          <div class="flex items-center justify-between mb-2">
            <h3 class="font-bold text-white text-sm">Cognitive Memory Graph</h3>
            <span class="text-[9px] font-mono px-2 py-0.5 rounded bg-emerald-950 text-emerald-300 border border-emerald-800">Predictive</span>
          </div>
          <p class="text-xs text-slate-400">
            Maps 12,000+ interconnected syllabus nodes to predict student failure probabilities days before the actual exam occurs.
          </p>
        </div>
      </div>
    </section>

    <!-- ============================================== -->
    <!-- SLIDE 14: CONCLUSION & GUARANTEE -->
    <!-- ============================================== -->
    <section id="slide-14" class="slide slide-hidden flex-col items-center justify-center text-center gap-5 w-full py-6">
      <div class="max-w-xl space-y-4">
        <div class="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-cyan-950/80 border border-cyan-500/40 text-cyan-300 text-xs font-bold">
          <span class="w-2 h-2 rounded-full bg-cyan-400"></span>
          THE PREP404 PROMISE
        </div>

        <h2 class="text-4xl sm:text-5xl font-black text-white leading-tight">
          PREP<span class="text-[#00F2FE]">404</span>
        </h2>

        <div class="text-xl sm:text-2xl font-black text-transparent bg-clip-text bg-gradient-to-r from-cyan-400 via-blue-400 to-purple-400">
          ERROR 404: FAILURE PERMANENTLY REMOVED.
        </div>

        <p class="text-slate-300 text-xs sm:text-sm leading-relaxed max-w-lg mx-auto">
          We replace anxiety and guesswork with deterministic engineering. By walking backward from your exam deadline, sharpening reflexes in daily live arenas, and deploying 8 specialized AI models, PREP404 guarantees examinees walk into test day with unmatched calm and absolute mastery.
        </p>

        <!-- 4 Stat Badges -->
        <div class="grid grid-cols-4 gap-2 pt-2">
          <div class="p-2.5 bg-slate-900/90 rounded-xl border border-cyan-500/30">
            <div class="text-xl font-black text-cyan-300 font-mono">7</div>
            <div class="text-[9px] uppercase text-slate-400 mt-0.5">Top Private Unis</div>
          </div>
          <div class="p-2.5 bg-slate-900/90 rounded-xl border border-purple-500/30">
            <div class="text-xl font-black text-purple-300 font-mono">8</div>
            <div class="text-[9px] uppercase text-slate-400 mt-0.5">Sector AI Models</div>
          </div>
          <div class="p-2.5 bg-slate-900/90 rounded-xl border border-amber-500/30">
            <div class="text-xl font-black text-amber-300 font-mono">Daily</div>
            <div class="text-[9px] uppercase text-slate-400 mt-0.5">8 PM Arena Mocks</div>
          </div>
          <div class="p-2.5 bg-slate-900/90 rounded-xl border border-emerald-500/30">
            <div class="text-xl font-black text-emerald-300 font-mono">100%</div>
            <div class="text-[9px] uppercase text-slate-400 mt-0.5">Deadline Calibrated</div>
          </div>
        </div>

        <div class="pt-4 flex flex-wrap justify-center gap-3">
          <a href="./PREP404_Pitch_Deck.pptx" download class="px-5 py-2.5 rounded-xl bg-gradient-to-r from-cyan-400 to-blue-500 text-slate-950 font-black text-xs shadow-[0_0_20px_rgba(0,242,254,0.4)] hover:brightness-110 transition flex items-center gap-2">
            <svg class="w-4 h-4" fill="currentColor" viewBox="0 0 20 20"><path fill-rule="evenodd" d="M3 17a1 1 0 011-1h12a1 1 0 110 2H4a1 1 0 01-1-1zm3.293-7.707a1 1 0 011.414 0L9 10.586V3a1 1 0 112 0v7.586l1.293-1.293a1 1 0 111.414 1.414l-3 3a1 1 0 01-1.414 0l-3-3a1 1 0 010-1.414z" clip-rule="evenodd"/></svg>
            <span>Download PowerPoint (.pptx)</span>
          </a>
          <button onclick="goToSlide(1); playFx('click');" class="px-4 py-2.5 rounded-xl glass-card hover:bg-slate-800 text-slate-200 font-bold text-xs border border-slate-700 transition">
            Restart Deck ↺
          </button>
        </div>

        <div class="text-[10px] text-slate-500 pt-2 font-mono">
          PREP404 Inc. • Dhaka, Bangladesh • contact@prep404.ai • www.prep404.ai
        </div>
      </div>
    </section>

  </main>

  <!-- BOTTOM THUMBNAILS & KEYBOARD HINTS -->
  <footer class="w-full glass-card border-t border-slate-800/80 px-4 md:px-8 py-2.5 flex items-center justify-between text-xs text-slate-400 sticky bottom-0 z-50">
    <div class="flex items-center gap-1.5 overflow-x-auto py-1 max-w-xl">
      ${Array.from({ length: 14 }).map((_, i) => `
        <button onclick="goToSlide(${i + 1}); playFx('click');" id="thumb-${i + 1}" class="w-6 h-6 rounded flex items-center justify-center font-mono text-[10px] font-bold ${i === 0 ? 'bg-cyan-500 text-slate-950 shadow-[0_0_8px_#00F2FE]' : 'bg-slate-800 hover:bg-slate-700 text-slate-300'} transition">
          ${(i + 1).toString().padStart(2, '0')}
        </button>
      `).join('')}
    </div>

    <div class="flex items-center gap-4 text-slate-400">
      <span class="hidden sm:inline text-[11px]">Navigate: <kbd class="px-1.5 py-0.5 rounded bg-slate-800 border border-slate-700 text-slate-300 font-mono text-[9px]">←</kbd> <kbd class="px-1.5 py-0.5 rounded bg-slate-800 border border-slate-700 text-slate-300 font-mono text-[9px]">→</kbd> or <kbd class="px-1.5 py-0.5 rounded bg-slate-800 border border-slate-700 text-slate-300 font-mono text-[9px]">Space</kbd></span>
      <span class="text-cyan-400 font-mono text-xs">PREP404 System v2.0</span>
    </div>
  </footer>

  <!-- SCRIPT LOGIC (ANIMATIONS, SOUND FX, DATA SWITCHERS) -->
  <script>
    let currentSlide = 1;
    const totalSlides = 14;
    let autoplayInterval = null;
    let soundEnabled = true;

    // Web Audio API Synthesizer (Zero External Audio Files)
    const AudioContext = window.AudioContext || window.webkitAudioContext;
    let audioCtx = null;

    function playFx(type) {
      if (!soundEnabled) return;
      try {
        if (!audioCtx) audioCtx = new AudioContext();
        if (audioCtx.state === 'suspended') audioCtx.resume();

        const osc = audioCtx.createOscillator();
        const gain = audioCtx.createGain();
        osc.connect(gain);
        gain.connect(audioCtx.destination);

        const now = audioCtx.currentTime;

        if (type === 'click') {
          osc.type = 'sine';
          osc.frequency.setValueAtTime(800, now);
          osc.frequency.exponentialRampToValueAtTime(400, now + 0.04);
          gain.gain.setValueAtTime(0.12, now);
          gain.gain.exponentialRampToValueAtTime(0.01, now + 0.04);
          osc.start(now);
          osc.stop(now + 0.04);
        } else if (type === 'slide') {
          osc.type = 'triangle';
          osc.frequency.setValueAtTime(320, now);
          osc.frequency.exponentialRampToValueAtTime(640, now + 0.07);
          gain.gain.setValueAtTime(0.1, now);
          gain.gain.exponentialRampToValueAtTime(0.01, now + 0.07);
          osc.start(now);
          osc.stop(now + 0.07);
        } else if (type === 'score') {
          // Rank-up chime
          osc.type = 'sine';
          osc.frequency.setValueAtTime(523.25, now); // C5
          osc.frequency.setValueAtTime(659.25, now + 0.08); // E5
          osc.frequency.setValueAtTime(783.99, now + 0.16); // G5
          osc.frequency.setValueAtTime(1046.50, now + 0.24); // C6
          gain.gain.setValueAtTime(0.15, now);
          gain.gain.exponentialRampToValueAtTime(0.01, now + 0.35);
          osc.start(now);
          osc.stop(now + 0.35);
        }
      } catch (e) {}
    }

    function toggleSound() {
      soundEnabled = !soundEnabled;
      document.getElementById('soundIcon').textContent = soundEnabled ? '🔊' : '🔇';
    }

    function updateSlide() {
      for (let i = 1; i <= totalSlides; i++) {
        const slide = document.getElementById('slide-' + i);
        const thumb = document.getElementById('thumb-' + i);
        if (slide) {
          if (i === currentSlide) {
            slide.classList.remove('slide-hidden');
            slide.classList.add('slide-active');
          } else {
            slide.classList.remove('slide-active');
            slide.classList.add('slide-hidden');
          }
        }
        if (thumb) {
          if (i === currentSlide) {
            thumb.className = "w-6 h-6 rounded flex items-center justify-center font-mono text-[10px] font-bold bg-cyan-500 text-slate-950 shadow-[0_0_8px_#00F2FE] transition";
          } else {
            thumb.className = "w-6 h-6 rounded flex items-center justify-center font-mono text-[10px] font-bold bg-slate-800 hover:bg-slate-700 text-slate-300 transition";
          }
        }
      }

      document.getElementById('currentSlideNum').textContent = currentSlide.toString().padStart(2, '0');
      const progress = (currentSlide / totalSlides) * 100;
      document.getElementById('progressBar').style.width = progress + '%';
    }

    function nextSlide() {
      playFx('slide');
      currentSlide = currentSlide < totalSlides ? currentSlide + 1 : 1;
      updateSlide();
    }

    function prevSlide() {
      playFx('slide');
      currentSlide = currentSlide > 1 ? currentSlide - 1 : totalSlides;
      updateSlide();
    }

    function goToSlide(n) {
      playFx('slide');
      currentSlide = n;
      updateSlide();
    }

    function toggleAutoplay() {
      const btnText = document.getElementById('autoplayText');
      if (autoplayInterval) {
        clearInterval(autoplayInterval);
        autoplayInterval = null;
        btnText.textContent = 'Auto';
      } else {
        autoplayInterval = setInterval(nextSlide, 5000);
        btnText.textContent = 'Pause';
      }
    }

    function toggleFullscreen() {
      if (!document.fullscreenElement) {
        document.documentElement.requestFullscreen().catch(() => {});
      } else {
        if (document.exitFullscreen) document.exitFullscreen();
      }
    }

    window.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowRight' || e.key === ' ' || e.key === 'PageDown') {
        e.preventDefault();
        nextSlide();
      } else if (e.key === 'ArrowLeft' || e.key === 'PageUp') {
        e.preventDefault();
        prevSlide();
      } else if (e.key.toLowerCase() === 'f') {
        toggleFullscreen();
      }
    });

    // Countdown to Nov 10, 2026
    const targetDate = new Date('2026-11-10T09:00:00+06:00').getTime();
    function updateCountdown() {
      const now = new Date().getTime();
      const diff = targetDate - now;
      if (diff > 0) {
        const d = Math.floor(diff / (1000 * 60 * 60 * 24));
        const h = Math.floor((diff % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
        const m = Math.floor((diff % (1000 * 60 * 60)) / (1000 * 60));
        const s = Math.floor((diff % (1000 * 60)) / 1000);
        document.getElementById('cd-days').textContent = d.toString().padStart(2, '0');
        document.getElementById('cd-hours').textContent = h.toString().padStart(2, '0');
        document.getElementById('cd-mins').textContent = m.toString().padStart(2, '0');
        document.getElementById('cd-secs').textContent = s.toString().padStart(2, '0');
      }
    }
    setInterval(updateCountdown, 1000);
    updateCountdown();

    // Timeline Scrubber Mode
    function setTimelineMode(days) {
      const label = document.getElementById('activeTimelineLabel');
      const b7 = document.getElementById('tBtn-7');
      const b30 = document.getElementById('tBtn-30');
      const b180 = document.getElementById('tBtn-180');

      [b7, b30, b180].forEach(b => {
        b.className = "py-1.5 rounded-lg text-xs font-semibold bg-slate-800 text-slate-300 hover:bg-slate-700 transition";
      });

      if (days === 7) {
        b7.className = "py-1.5 rounded-lg text-xs font-black bg-cyan-500 text-slate-950 transition";
        label.textContent = "7-Day Sprint (Nov 10)";
        document.getElementById('p1-label').textContent = "Phase 1: Math & English Baseline Fix";
        document.getElementById('p1-time').textContent = "Days 1 - 2";
        document.getElementById('p2-label').textContent = "Phase 2: BRAC, EWU, NSU Question Types";
        document.getElementById('p2-time').textContent = "Days 3 - 4";
        document.getElementById('p3-label').textContent = "Phase 3: Speed Drills & Negative Defense";
        document.getElementById('p3-time').textContent = "Days 5 - 6";
        document.getElementById('p4-label').textContent = "Phase 4: Full Timed Mock & Calm Protocol";
        document.getElementById('p4-time').textContent = "Day 7 (Nov 10)";
      } else if (days === 30) {
        b30.className = "py-1.5 rounded-lg text-xs font-black bg-cyan-500 text-slate-950 transition";
        label.textContent = "30-Day Regular Crash";
        document.getElementById('p1-label').textContent = "Phase 1: Syllabus Gap Identification";
        document.getElementById('p1-time').textContent = "Days 1 - 7";
        document.getElementById('p2-label').textContent = "Phase 2: High-Frequency Topic Drills";
        document.getElementById('p2-time').textContent = "Days 8 - 18";
        document.getElementById('p3-label').textContent = "Phase 3: Synchronous Arena Testing";
        document.getElementById('p3-time').textContent = "Days 19 - 26";
        document.getElementById('p4-label').textContent = "Phase 4: Final 4 Full Mocks & Autopsy";
        document.getElementById('p4-time').textContent = "Days 27 - 30";
      } else {
        b180.className = "py-1.5 rounded-lg text-xs font-black bg-cyan-500 text-slate-950 transition";
        label.textContent = "HSC 2027 (Longitudinal)";
        document.getElementById('p1-label').textContent = "Phase 1: NCTB Core Theory & Formulae";
        document.getElementById('p1-time').textContent = "Month 1 - 3";
        document.getElementById('p2-label').textContent = "Phase 2: Chapter-Wise Board Past Papers";
        document.getElementById('p2-time').textContent = "Month 4 - 5";
        document.getElementById('p3-label').textContent = "Phase 3: National Arena Ranked Simulation";
        document.getElementById('p3-time').textContent = "Month 6";
        document.getElementById('p4-label').textContent = "Phase 4: Pre-Admission Readiness Matrix";
        document.getElementById('p4-time').textContent = "Board Exam";
      }
    }

    // Arena Simulation
    function runArenaSimulation() {
      const rank = Math.floor(Math.random() * 20) + 1;
      const percentile = (96.5 + Math.random() * 3.4).toFixed(1);
      const acc = (87 + Math.random() * 11).toFixed(1);
      const pen = -(Math.random() * 1.5).toFixed(2);

      document.getElementById('arenaRank').textContent = '#' + rank;
      document.getElementById('arenaPercentile').textContent = percentile + 'th Percentile';
      document.getElementById('arenaAccuracy').textContent = acc + '%';
      document.getElementById('arenaPenalty').textContent = pen;
    }

    // Interactive Private Universities Hub (All 7 Universities Profiled)
    const uniData = {
      'BRAC': {
        name: 'BRAC University Admission Track',
        code: 'BRAC UNIVERSITY',
        summary: 'Emphasis on Reading Comprehension, Sentence Completion, and Quantitative Aptitude. Pacing: 100 questions in 90 minutes with zero calculator allowance.',
        weights: [
          { sub: 'English (Grammar & Reading)', pct: '40%' },
          { sub: 'Quantitative Aptitude', pct: '40%' },
          { sub: 'General Knowledge & Logic', pct: '20%' }
        ],
        strategy: [
          '• Mental Math Drills: Ratio, profit/loss, and geometry shortcuts.',
          '• Critical Reading: Inference traps & sentence completion words.',
          '• Daily 8 PM Arena: Predictive cut-off benchmarking.'
        ]
      },
      'EWU': {
        name: 'East West University Admission Track',
        code: 'EAST WEST UNIVERSITY',
        summary: 'Rigorous assessment in High School Mathematics, Basic Sciences (for CSE/EEE), and English Grammar. Focuses heavily on speed-solving fundamentals.',
        weights: [
          { sub: 'Mathematics & Aptitude', pct: '45%' },
          { sub: 'English Language Skills', pct: '35%' },
          { sub: 'General Science & ICT', pct: '20%' }
        ],
        strategy: [
          '• Algebra Mastery: Quadratics, inequalities, and functions.',
          '• Grammar Elimination: Subject-verb and modifier errors.',
          '• Timed Mock Drills: Target 50s per question.'
        ]
      },
      'NSU': {
        name: 'North South University Admission Track',
        code: 'NORTH SOUTH UNIVERSITY',
        summary: 'Bangladesh’s highest-volume private university admission. Highly competitive Math and English sections modeled closely after SAT Level 1 questions.',
        weights: [
          { sub: 'English (Grammar & Vocabulary)', pct: '40%' },
          { sub: 'General Math & Algebra', pct: '40%' },
          { sub: 'Reading Comprehension', pct: '20%' }
        ],
        strategy: [
          '• SAT Math Level 1 Shortcuts: Fast algebraic substitutions.',
          '• High-Frequency Vocab: Barron’s top 350 word vectors.',
          '• Time Management: Flag-and-skip strategy drills.'
        ]
      },
      'AIUB': {
        name: 'American International University-Bangladesh Track',
        code: 'AIUB ADMISSIONS',
        summary: 'Strong focus on Quantitative Reasoning, Basic Computer Knowledge, and English Grammar with specific sections for Engineering and Business.',
        weights: [
          { sub: 'Quantitative Reasoning', pct: '40%' },
          { sub: 'English Mechanics & Reading', pct: '35%' },
          { sub: 'Basic Computing & Logic', pct: '25%' }
        ],
        strategy: [
          '• Computing & ICT Basics: Number systems & basic logic.',
          '• Quantitative Problem Solving: Word problems & geometry.',
          '• Rapid MCQ Pacing: 80 questions in 60 minutes.'
        ]
      },
      'IUB': {
        name: 'Independent University, Bangladesh Track',
        code: 'INDEPENDENT UNIVERSITY, BANGLADESH',
        summary: 'Focuses on analytical reasoning, English writing skills, and foundational mathematical comprehension. Aligned with Liberal Arts and Science streams.',
        weights: [
          { sub: 'English Proficiency', pct: '40%' },
          { sub: 'Mathematics & Quantitative', pct: '35%' },
          { sub: 'Analytical & Critical Thinking', pct: '25%' }
        ],
        strategy: [
          '• Analytical Reasoning: Logic puzzles and statement deductions.',
          '• Contextual English: Transition words and passage analysis.',
          '• High-Yield Mock Tests: Predictive cut-off calibration.'
        ]
      },
      'UIU': {
        name: 'United International University Track',
        code: 'UNITED INTERNATIONAL UNIVERSITY',
        summary: 'Known for its rigorous CSE and Data Science programs. Entrance exam tests Higher Math, Physics fundamentals, and Technical English comprehension.',
        weights: [
          { sub: 'Mathematics (Higher Math base)', pct: '45%' },
          { sub: 'English & Vocabulary', pct: '30%' },
          { sub: 'Analytical Reasoning & Physics', pct: '25%' }
        ],
        strategy: [
          '• Higher Math Vectors & Calculus: Rapid problem solving.',
          '• Technical English: Reading scientific summaries.',
          '• Engineering Stream Drills: Special speed formulas.'
        ]
      },
      'AUST': {
        name: 'Ahsanullah University of Science & Tech Track',
        code: 'AUST ENGINEERING & ARCHITECTURE',
        summary: 'The most competitive engineering private university exam. Tests high-level Physics, Chemistry, Higher Mathematics, and English with heavy negative marking.',
        weights: [
          { sub: 'Higher Mathematics', pct: '35%' },
          { sub: 'Physics (Mechanics & Electricity)', pct: '35%' },
          { sub: 'Chemistry & English', pct: '30%' }
        ],
        strategy: [
          '• Engineering Math & Physics: Strict BUET-style MCQ drills.',
          '• Negative Marking Defense: Teaches calculated elimination.',
          '• Formula Memory Retrieval: 15-year past question trends.'
        ]
      }
    };

    function selectPrivateUni(code) {
      const pills = document.querySelectorAll('.uni-pill');
      pills.forEach(p => {
        if (p.textContent === code) {
          p.className = "uni-pill p-2 rounded-xl bg-cyan-500 text-slate-950 font-black text-xs text-center shadow-[0_0_12px_#00F2FE] transition";
        } else {
          p.className = "uni-pill p-2 rounded-xl glass-card text-slate-300 hover:text-white font-bold text-xs text-center transition";
        }
      });

      const d = uniData[code];
      document.getElementById('uniBadgeCode').textContent = d.code;
      document.getElementById('uniNameTitle').textContent = d.name;
      document.getElementById('uniSummary').textContent = d.summary;

      document.getElementById('uniWeights').innerHTML = d.weights.map(w => 
        '<div class="flex justify-between text-slate-300"><span>' + w.sub + '</span><span class="font-bold text-cyan-300">' + w.pct + '</span></div>'
      ).join('');

      document.getElementById('uniSprintStrategy').innerHTML = d.strategy.map(s => 
        '<div>' + s + '</div>'
      ).join('');
    }

    // 8 Sector AI Models Data
    const domainModels = [
      {
        badge: "PRIORITY 1: FLAGSHIP SPRINT",
        title: "Private University Admission AI",
        desc: "Optimized for BRAC, EWU, NSU, AIUB, IUB, UIU, and AUST. Specializes in rapid no-calculator mental math, algebraic shortcuts, grammar trap distractors, and AUST engineering physics/math modules.",
        corpus: [
          "• 15 Years of Past Admission Tests (All 7 Unis)",
          "• SAT Math Level 1 / Algebra & Geometry",
          "• High-Frequency Vocabulary & Sentence Completion",
          "• AUST Engineering Mathematics Modules"
        ],
        trap: "Trap Recognition: Catches common distractors such as misinterpreting 'except/least' in reading passages or quadratic sign flips under time pressure."
      },
      {
        badge: "PRIORITY 2: ADAPTIVE ROUTER",
        title: "Digital SAT & English Medium AI",
        desc: "Simulates CollegeBoard's multi-stage adaptive module routing (Module 1 difficulty score routes examinees to easy or hard Module 2). Aligned with Cambridge/Edexcel O/A Levels and National English Version.",
        corpus: [
          "• Official CollegeBoard Digital SAT Question Banks",
          "• Cambridge & Edexcel Marking Guidelines (Physics/Math)",
          "• Desmos Graphing Calculator Optimization Hacks",
          "• 3,500 Academic Vocabulary Context Vectors"
        ],
        trap: "Adaptive Traps: Teaches students how to protect their scores on the first 10 questions to guarantee entry into the 700+ scoring Module 2 branch."
      },
      {
        badge: "PRIORITY 3: 2-YEAR LONGITUDINAL",
        title: "HSC 2027 Academic AI Model",
        desc: "Ingests the entire NCTB curriculum across Science, Commerce, and Humanities. Secures board exam GPA 5.0 while building deep conceptual foundations for future university admissions.",
        corpus: [
          "• All NCTB Prescribed Board Textbooks (1st & 2nd Paper)",
          "• 15-Year HSC Board Exam Question Classification",
          "• Top College Test Paper Examination Trends",
          "• Formula Derivations & Step Validation"
        ],
        trap: "Board MCQ Traps: Resolves ambiguous wording, unit conversion slips, and tricky sign conversions in Physics, Chemistry, and Higher Math."
      },
      {
        badge: "PRIORITY 4: ADMISSION WAR ROOM",
        title: "Public University Admission AI",
        desc: "Specialized unit models for Dhaka University (Ka, Kha, Ga, IBA), Medical (MBBS/BDS), BUET/CKRUET Engineering, and GST Cluster with severe negative marking defense (-0.25).",
        corpus: [
          "• 25 Years of DU, BUET, and Medical Past Papers",
          "• Medical Biology & Chemistry High-Yield NCERT/NCTB Extracts",
          "• Advanced Engineering Calculus & Vector Shortcuts",
          "• IBA Critical Reasoning & Sentence Equivalence"
        ],
        trap: "Negative Marking Defense: Trains examinees on when to attempt a 50-50 elimination and when to walk away from a dangerous trap question."
      },
      {
        badge: "PRIORITY 5: FOUNDATION SCAFFOLD",
        title: "SSC Batch (Future HSC 2028) AI",
        desc: "Provides a conceptual bridge from Class 9-10 board syllabus to college-level rigor. Dedicated modules for Notre Dame (NDC), Holy Cross, and St. Joseph college screening exams.",
        corpus: [
          "• NCTB Class 9-10 Comprehensive Syllabus",
          "• NDC / Holy Cross College Screening Past Questions",
          "• Middle-School Misconception Ontology",
          "• Interactive Visual Scaffolding"
        ],
        trap: "Scaffolding: Detects foundational algebraic and geometry deficits that will cause failure in 11th-grade college courses."
      },
      {
        badge: "PRIORITY 6: 99TH-PERCENTILE",
        title: "GRE & GMAT Global AI Model",
        desc: "Algorithmic preparation engine for ETS GRE General (Quant, Verbal, AWA) and GMAC GMAT Focus Edition (Data Insights, Quant, Verbal) aimed at top US, European, and Asian graduate programs.",
        corpus: [
          "• Official ETS GRE & GMAC GMAT Official Guides",
          "• Advanced Multi-Source Data Insights Reasoning Corpus",
          "• 4,000-Word High-Frequency GRE Etymology & Sentence Equivalence",
          "• Advanced Number Theory & Combinatorics Modules"
        ],
        trap: "Trap-Option Dismantler: Deconstructs subtle semantic traps placed in Reading Comprehension passages and Data Insights tables."
      },
      {
        badge: "PRIORITY 7: SPEED RECRUITMENT",
        title: "Government Job Exam AI Model",
        desc: "Trained on Bangladesh Bank AD, Combined 8-9 Bank Officer, Primary Assistant Teacher, NTRCA, and 10th-16th grade non-cadre recruitment exams. Extreme focus on rapid mental math.",
        corpus: [
          "• 50,000+ Categorized Government Job Exam MCQs",
          "• Daily Bangladesh & International Current Affairs RSS Feeds",
          "• IBA & Arts Faculty Bank Exam Question Archives",
          "• Bangla Grammar, Literature & Idiom Mnemonics"
        ],
        trap: "Mental Arithmetic Hacks: Unit-digit elimination, option back-substitution, and formula shortcuts without scratch paper under 40s limits."
      },
      {
        badge: "PRIORITY 8: 200-MARK CADRE",
        title: "BCS Preliminary AI Model",
        desc: "The definitive AI model for Bangladesh Civil Service cadre preliminary exams. Spans all 10 subjects with deep retrieval over the constitution, Liberation War history, geography, and disaster management.",
        corpus: [
          "• Constitution of Bangladesh & Historical Archives",
          "• 10th to 46th BCS Preliminary Past Question Taxonomy",
          "• National Economic Survey & International Geopolitical Treaties",
          "• Ethics, Values & Good Governance Situational Questions"
        ],
        trap: "Cutoff Threshold Calibration: Guides candidates to reach the safe 120-130 mark target range while strictly protecting against -0.50 deductions."
      }
    ];

    function selectDomainAI(idx) {
      const btns = document.querySelectorAll('.domain-btn');
      btns.forEach((b, i) => {
        if (i === idx) {
          b.className = "domain-btn p-2.5 rounded-xl glass-card border border-cyan-400 bg-cyan-950/40 text-left transition scale-102";
        } else {
          b.className = "domain-btn p-2.5 rounded-xl glass-card border border-slate-800 text-left transition hover:scale-102";
        }
      });

      const d = domainModels[idx];
      document.getElementById('inspectBadge').textContent = d.badge;
      document.getElementById('inspectTitle').textContent = d.title;
      document.getElementById('inspectDesc').textContent = d.desc;
      document.getElementById('inspectCorpus').innerHTML = d.corpus.map(item => '<li>' + item + '</li>').join('');
      document.getElementById('inspectTrap').innerHTML = '<strong class="text-cyan-400">Diagnostic Focus:</strong> ' + d.trap;
    }
  </script>
</body>
</html>
`;

// Save in workspace
const workspaceHtmlPath = path.resolve(__dirname, 'presentation.html');
fs.writeFileSync(workspaceHtmlPath, htmlContent, 'utf8');
console.log('SUCCESS: Generated updated animated presentation at:', workspaceHtmlPath);

// Save in artifact directory
const artifactHtmlPath = 'C:\\Users\\rhrak\\.gemini\\antigravity\\brain\\ce95a849-cb27-4f08-9277-cff786d48743\\presentation.html';
fs.writeFileSync(artifactHtmlPath, htmlContent, 'utf8');
console.log('SUCCESS: Generated updated artifact presentation at:', artifactHtmlPath);
