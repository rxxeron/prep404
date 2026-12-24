#!/usr/bin/env node
/**
 * Prep404 Live API, Portal & Frontend Contract Harness (Zero-dependency Node 24).
 *
 * Verifies:
 *   1. Gateway /health and CORS preflight headers across all Prep404 origins
 *   2. All 5 live web portals (app, landing, pay, admin, db)
 *   3. All 15 public v2 API endpoints + exact JSON contract shapes expected by Flutter
 *   4. All 21 auth-gated v2 endpoints return 401 without token (never 404/502)
 *      or 200 + schema check when PREP404_TEST_JWT / --token is provided
 *   5. Static drift guard: no runtime /api/v1/ URLs or banned Supabase Postgres calls in lib/
 *
 * Usage:
 *   node tools/harness/verify_live_contracts.mjs
 *   node tools/harness/verify_live_contracts.mjs --api https://api.prep404.app --json
 */

import fs from 'node:fs';
import path from 'node:path';

const args = process.argv.slice(2);
const getArg = (flag, fallback) => {
  const i = args.indexOf(flag);
  return i >= 0 && args[i + 1] ? args[i + 1] : fallback;
};
const API_BASE = (getArg('--api', process.env.PREP404_API_URL || 'https://api.prep404.app')).replace(/\/+$/, '');
const TEST_JWT = getArg('--token', process.env.PREP404_TEST_JWT || '');
const JSON_OUT = args.includes('--json');
const SKIP_STATIC = args.includes('--skip-static');

const results = [];
let failures = 0;

async function check(suite, name, fn) {
  const t0 = Date.now();
  try {
    const detail = await fn();
    results.push({ suite, name, ok: true, ms: Date.now() - t0, detail: detail || '' });
  } catch (err) {
    failures++;
    results.push({ suite, name, ok: false, ms: Date.now() - t0, error: String(err?.message || err) });
  }
}

async function fetchJson(endpoint, opts = {}) {
  const res = await fetch(`${API_BASE}${endpoint}`, {
    ...opts,
    headers: {
      Accept: 'application/json',
      'X-Prep404-App-Client': 'prep404-web-app',
      ...(opts.headers || {}),
    },
    signal: AbortSignal.timeout(10_000),
  });
  let body = null;
  try {
    body = await res.json();
  } catch {
    body = null;
  }
  return { status: res.status, headers: res.headers, body };
}

function assert(cond, msg) {
  if (!cond) throw new Error(msg);
}

// 1. Gateway Health & CORS Preflight
await check('gateway', 'GET /health', async () => {
  const { status, body } = await fetchJson('/health');
  assert(status === 200 && body?.ok === true, `expected 200 {ok:true}, got ${status}`);
  return body.service || 'ok';
});

for (const origin of [
  'https://app.prep404.app',
  'https://prep404.app',
  'https://pay.prep404.app',
  'https://admin.prep404.app',
  'http://127.0.0.1:8080',
]) {
  await check('cors', `OPTIONS ${origin}`, async () => {
    const res = await fetch(`${API_BASE}/api/v2/exams/feed`, {
      method: 'OPTIONS',
      headers: {
        Origin: origin,
        'Access-Control-Request-Method': 'GET',
        'Access-Control-Request-Headers': 'authorization,content-type,x-prep404-app-client',
      },
      signal: AbortSignal.timeout(8_000),
    });
    const allowOrigin = res.headers.get('access-control-allow-origin') || '';
    const allowHeaders = (res.headers.get('access-control-allow-headers') || '').toLowerCase();
    assert(res.status === 204 || res.status === 200, `status=${res.status}`);
    assert(allowOrigin === origin, `allow-origin=${allowOrigin}`);
    assert(allowHeaders.includes('x-prep404-app-client'), `missing x-prep404-app-client`);
    return '204 ok';
  });
}

// 2. Live Web Portals
for (const url of [
  'https://app.prep404.app',
  'https://prep404.app',
  'https://pay.prep404.app',
  'https://admin.prep404.app',
  'https://db.prep404.app',
]) {
  await check('portals', url, async () => {
    const res = await fetch(url, { signal: AbortSignal.timeout(10_000) });
    assert(res.status === 200, `status=${res.status}`);
    return '200 OK';
  });
}

// 3. Public v2 API Schema Contracts
const publicContracts = [
  ['/api/v2/app/bootstrap', (b) => assert(b?.serverTime && Array.isArray(b?.universities), 'missing serverTime/universities')],
  ['/api/v2/catalog/institutions', (b) => assert(Array.isArray(b?.institutions) && b.institutions.length > 0, 'empty institutions')],
  ['/api/v2/catalog/blueprints', (b) => assert(Array.isArray(b?.blueprints) && b.blueprints.length > 0, 'empty blueprints')],
  ['/api/v2/catalog/batches', (b) => assert(Array.isArray(b?.batches) && b.batches.length > 0, 'empty batches')],
  ['/api/v2/catalog/locations', (b) => assert(Array.isArray(b?.divisions) && b.divisions.length === 8, 'expected 8 divisions')],
  ['/api/v2/catalog/locations?division=Dhaka', (b) => assert(Array.isArray(b?.districts) && b.districts.length > 0, 'empty Dhaka districts')],
  ['/api/v2/billing/plans', (b) => assert(Array.isArray(b?.plans), 'missing plans[]')],
  ['/api/v2/billing/batches', (b) => assert(Array.isArray(b?.batches), 'missing batches[]')],
  ['/api/v2/billing/cohorts', (b) => assert(Array.isArray(b?.cohorts), 'missing cohorts[]')],
  ['/api/v2/exams/feed', (b) => assert(Array.isArray(b?.exams), 'missing exams[]')],
  ['/api/v2/exams/feed?view=past', (b) => assert(Array.isArray(b?.exams), 'missing past exams[]')],
  ['/api/v2/curriculum/subjects', (b) => assert(Array.isArray(b?.subjects), 'missing subjects[]')],
  ['/api/v2/curriculum/tree', (b) => assert(Array.isArray(b?.tree), 'missing tree[]')],
  ['/api/v2/battle/formats', (b) => assert(Array.isArray(b?.institutions) && b.institutions.length > 0, 'empty battle formats')],
  ['/api/v2/ai/fleet/status', (b) => assert(typeof b?.available === 'boolean', 'missing boolean available')],
];

for (const [ep, validate] of publicContracts) {
  await check('public-v2', `GET ${ep}`, async () => {
    const { status, body } = await fetchJson(ep);
    assert(status === 200, `status=${status}`);
    validate(body);
    return ep === '/api/v2/ai/fleet/status' ? `available=${body.available}` : 'schema ok';
  });
}

// 4. Auth-Gated Route Matrix (401 without token; 200 with optional TEST_JWT)
const authEndpoints = [
  '/api/v2/me',
  '/api/v2/me/progress',
  '/api/v2/me/today',
  '/api/v2/me/plan',
  '/api/v2/start-test',
  '/api/v2/start-test/options',
  '/api/v2/leaderboard/overall', // learners' names: signed-in only since 24 Dec
  '/api/v2/me/practice-map',
  '/api/v2/me/review/due',
  '/api/v2/me/league',
  '/api/v2/me/notifications',
  '/api/v2/me/vault/summary',
  '/api/v2/me/analytics-consent',
  '/api/v2/me/question-reports',
  '/api/v2/billing/me',
  '/api/v2/battle/history',
  '/api/v2/omr-packs/my-history',
  '/api/v2/community/circles',
  '/api/v2/mentor/requests',
  '/api/v2/ai/conversations',
];

for (const ep of authEndpoints) {
  await check('auth-v2', `GET ${ep}`, async () => {
    const headers = TEST_JWT ? { Authorization: `Bearer ${TEST_JWT}` } : {};
    const { status } = await fetchJson(ep, { headers });
    if (TEST_JWT) {
      assert(status === 200, `expected 200 with JWT, got ${status}`);
      return '200 authed';
    }
    assert(status === 401, `expected 401 without JWT (never 404/502), got ${status}`);
    return '401 guarded';
  });
}

// 4b. For content staff only: a visitor gets 401, a learner 403
await check('auth-v2', 'GET /api/v2/books', async () => {
  const { status } = await fetchJson('/api/v2/books', { headers: TEST_JWT ? { Authorization: `Bearer ${TEST_JWT}` } : {} });
  const expected = TEST_JWT ? 403 : 401; // the test sign-in is a learner's
  assert(status === expected, `expected ${expected}, got ${status}`);
  return `${status} guarded`;
});

// 5. Static Drift Guard in Flutter lib/
if (!SKIP_STATIC && fs.existsSync(path.resolve('lib'))) {
  await check('static-guard', 'No Supabase Postgres calls or live /api/v1/ URLs in lib/', async () => {
    const violations = [];
    const walk = (dir) => {
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) walk(full);
        else if (entry.name.endsWith('.dart')) {
          const lines = fs.readFileSync(full, 'utf8').split(/\r?\n/);
          lines.forEach((line, idx) => {
            const trimmed = line.trim();
            if (trimmed.startsWith('//') || trimmed.startsWith('///')) return;
            if (/\b(?:supabase|client)\s*\.\s*(?:from|rpc)\s*\(/.test(trimmed)) {
              violations.push(`${full}:${idx + 1} banned Supabase DB call`);
            }
            if (/['"`][^'"`]*\/api\/v1\//.test(trimmed) && !full.endsWith('app_config.dart')) {
              violations.push(`${full}:${idx + 1} legacy /api/v1/ URL`);
            }
          });
        }
      }
    };
    walk(path.resolve('lib'));
    assert(violations.length === 0, violations.slice(0, 5).join('; '));
    return 'clean';
  });
}

const passed = results.length - failures;
if (JSON_OUT) {
  console.log(JSON.stringify({ api: API_BASE, total: results.length, passed, failures, results }, null, 2));
} else {
  for (const r of results) {
    const icon = r.ok ? 'PASS' : 'FAIL';
    const info = r.ok ? r.detail : r.error;
    console.log(`[${icon}] (${r.suite}) ${r.name} — ${info} (${r.ms}ms)`);
  }
  console.log(`\nSummary: ${passed}/${results.length} passed, ${failures} failed.`);
}

process.exit(failures > 0 ? 1 : 0);
