// Role matrix: signs in as narrow and combined staff roles against a local System backend and walks
// every Console screen in the web build, on a phone and a desktop viewport.
//
//   services/system: npx wrangler d1 migrations apply eduxal-system --local && npx wrangler dev --port 8787  (.dev.vars DEV=1)
//   apps/staff:      flutter build web --no-web-resources-cdn --dart-define=API=http://localhost:8787
//                    python3 -m http.server 8080 -d build/web
//   node test/roles/matrix.mjs        (needs the playwright package; BASE, APP, ADMIN override the defaults)
//
// For each persona it checks:
//  - the sections Console shows (bottom bar + More) equal what /system/me says the persona may use;
//  - every shown section, and the detail pages reached from it, load without a 403 or 5xx from the API
//    and without an error state;
//  - add buttons only show when the persona holds the matching create permission;
//  - sections it may not use are not reachable by URL with data on them.
import { readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
// playwright: from the project, or a global install (NODE_PATH).
const { chromium } = createRequire(import.meta.url)('playwright');

const BASE = process.env.BASE ?? 'http://localhost:8787';
const APP = process.env.APP ?? 'http://localhost:8080';
const ADMIN = process.env.ADMIN ?? '+254700000001';
const only = process.env.ONLY?.split(',');
const failures = [];
// Every button each persona sees on each page (written to BUTTONS, for review).
const buttons = {};
const grab = (persona, page, t) => {
  (buttons[persona] ??= {})[page] = [...new Set([...t.matchAll(/button "([^"]+)"/g)].map((m) => m[1].replace(/\d[\d,.:% ]*/g, '#').slice(0, 60)))];
};
let checks = 0;
const check = (ok, persona, what, extra) => {
  checks++;
  if (!ok) failures.push(`${persona}: ${what}${extra === undefined ? '' : ' ' + JSON.stringify(extra)}`);
};

async function call(method, path, { token, json } = {}) {
  const headers = {};
  if (token) headers.authorization = `Bearer ${token}`;
  if (json !== undefined) headers['content-type'] = 'application/json';
  const res = await fetch(BASE + path, { method, headers, body: json === undefined ? undefined : JSON.stringify(json) });
  const t = await res.text();
  let body;
  try { body = t ? JSON.parse(t) : null; } catch { body = t; }
  return { status: res.status, body };
}
const phone = () => '+2547' + String(Math.floor(Math.random() * 1e8)).padStart(8, '0');
async function signIn(p, name) {
  const login = await call('POST', '/auth/login', { json: { phone: p } });
  if (login.status !== 200) throw new Error('login ' + JSON.stringify(login));
  const v = await call('POST', '/auth/verify', { json: { phone: p, code: login.body.code, device: { name: 'Matrix', platform: 2 } } });
  if (v.body.next === 'signed_in') return v.body;
  const s = await call('POST', '/auth/setup', { token: v.body.setup, json: { name, terms: true, device: { name: 'Matrix', platform: 2 } } });
  return s.body;
}

// The sections, read from nav.dart so the test follows the app.
const nav = readFileSync(new URL('../../lib/nav.dart', import.meta.url), 'utf8').replace(/\s+/g, ' ');
const sections = [...nav.matchAll(/Section\( ?'(\w+)', '([^']+)', '([^']+)', LucideIcons\.\w+, '([^']+)', '\w+', (?:\(\) => true|_any\(\[(.*?)\]\))/g)].map((m) => ({
  id: m[1], label: m[2], short: m[3], path: m[4],
  needs: m[5] ? [...m[5].matchAll(/\('([^']+)', '([^']+)'\)/g)].map((x) => [x[1], x[2]]) : null,
}));
if (sections.length < 14) throw new Error('could not read sections from nav.dart: ' + sections.length);
const holds = (can, r, a) => (can[r]?.[a] ?? []).length > 0;

// Add buttons and the permission each needs (resource, action).
const adds = {
  '/schools': ['Register', 'schools', 'register'],
  '/curriculum': ['Add', 'curriculums', 'create'],
  '/countries': ['Add', 'countries', 'add'],
  '/staff': ['Add', 'employments', 'hire'],
  '/users': ['Invite', 'users', 'invite'],
  '/roles': ['New', 'roles', 'create'],
  '/departments': ['Add', 'departments', 'create'],
  '/hiring': ['New', 'openings', 'create'],
};

// --- Seed.
const admin = await signIn(ADMIN, 'Admin Person');
const A = admin.access;
const stamp = Date.now();
const cur = (await call('POST', '/system/curriculums', { token: A, json: { name: 'Matrix ' + stamp, description: 'Role matrix' } })).body;
await call('PUT', `/system/curriculums/${cur.id}/countries/KE`, { token: A });
const g7 = (await call('POST', `/system/curriculums/${cur.id}/grades`, { token: A, json: { name: 'Grade 7' } })).body;
const g8 = (await call('POST', `/system/curriculums/${cur.id}/grades`, { token: A, json: { name: 'Grade 8' } })).body;
const maths = (await call('POST', `/system/grades/${g7.id}/subjects`, { token: A, json: { name: 'Mathematics' } })).body;
const sci = (await call('POST', `/system/grades/${g8.id}/subjects`, { token: A, json: { name: 'Science' } })).body;
const topic = (await call('POST', `/system/subjects/${maths.id}/topics`, { token: A, json: { name: 'Fractions' } })).body;
const lesson = (await call('POST', `/system/topics/${topic.id}/lessons`, { token: A, json: { name: 'Adding fractions', minutes: 40 } })).body;
const other = (await call('POST', '/system/curriculums', { token: A, json: { name: 'Other ' + stamp } })).body;

const R = {
  admin: '000000000000000000000001', head: '000000000000000000000002', author: '000000000000000000000003', reviewer: '000000000000000000000004',
  viewer: '000000000000000000000005', recruiter: '000000000000000000000006', support: '000000000000000000000008', finance: '000000000000000000000009',
};
async function staff(name, setup) {
  const p = phone();
  const h = await call('POST', '/system/staff', { token: A, json: { phone: p, name, title: name } });
  if (h.status !== 201) throw new Error('hire ' + JSON.stringify(h));
  for (const s of setup) await s(h.body.id);
  return signIn(p, name);
}
const role = (r, scope = 5, object) => (id) => call('POST', '/system/relations', { token: A, json: { role: r, scope, object, kind: 0, holder: id } });
const headOf = (curId) => (id) => call('PUT', `/system/curriculums/${curId}/members/${id}`, { token: A, json: { relationship: 1 } });
const deptHead = (id) => call('PUT', `/system/departments/000000000000000000000065/members/${id}`, { token: A, json: { head: true } });

const personas = {
  admin: () => Promise.resolve(admin),
  support: () => staff('Sam Support', [role(R.support)]),
  finance: () => staff('Fay Finance', [role(R.finance)]),
  recruiter: () => staff('Rob Recruiter', [role(R.recruiter)]),
  viewer: () => staff('Val Viewer', [role(R.viewer)]),
  'reviewer (Grade 7 Maths)': () => staff('Rita Reviewer', [role(R.reviewer, 2, maths.id)]),
  'author (Grade 7 Maths)': () => staff('Ann Author', [role(R.author, 2, maths.id)]),
  'curriculum head (relationship)': () => staff('Hal Head', [headOf(cur.id)]),
  'department head': () => staff('Dee Dept', [deptHead]),
  'reviewer + support': () => staff('Combo Person', [role(R.reviewer, 2, maths.id), role(R.support)]),
  'head + recruiter': () => staff('Hana Hires', [headOf(cur.id), role(R.recruiter)]),
  'no roles': () => staff('Nora None', []),
};

// --- Walk.
const browser = await chromium.launch();
const textOf = async (p) => (await p.locator('body').ariaSnapshot({ timeout: 10000 }).catch(() => '')) || '';
// The app is loaded once per persona; later pages are reached by changing the hash, as a link would.
async function open(p, path) {
  if (!p.url().startsWith(APP)) {
    await p.goto(`${APP}/`);
    await p.waitForTimeout(3500);
    await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  }
  await p.evaluate((h) => { location.hash = h; }, '#' + path);
  await p.waitForTimeout(2200);
}
for (const [name, make] of Object.entries(personas)) {
  if (only && !only.some((o) => name.startsWith(o))) continue;
  const tok = await make();
  const me = await call('GET', '/system/me', { token: tok.access });
  const can = me.status === 200 ? me.body.can : {};
  const expected = sections.filter((s) => !s.needs || s.needs.some(([r, a]) => holds(can, r, a)));
  const hidden = sections.filter((s) => !expected.includes(s));

  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 } });
  await ctx.addInitScript((t) => {
    if (!sessionStorage.getItem('seeded')) {
      localStorage.setItem('flutter.eduxal.staff.tokens', JSON.stringify(JSON.stringify({ access: t.access, refresh: t.refresh, expires: t.expires })));
      sessionStorage.setItem('seeded', '1');
    }
  }, tok);
  const p = await ctx.newPage();
  const bad = [];
  p.on('response', (r) => {
    if (r.url().startsWith(BASE) && (r.status() === 403 || r.status() >= 500)) bad.push(`${r.status()} ${r.request().method()} ${r.url().slice(BASE.length)}`);
  });
  const errs = [];
  p.on('pageerror', (e) => errs.push(String(e).slice(0, 200)));

  // Sections shown on a phone: bottom bar (on Home) + More page.
  await open(p, '/');
  const bar = await textOf(p);
  await open(p, '/more');
  const more = bar + '\n' + (await textOf(p));
  if (me.status !== 200) {
    check(/for Eduxal staff/.test(more), name, 'non-staff notice', more.slice(0, 200));
    await ctx.close();
    continue;
  }
  const shown = sections.filter((s) => new RegExp(`button "(${s.short} ${s.short}|${s.label}( [\\d,]+)?)"`).test(more));
  const ids = (l) => l.map((s) => s.id).sort().join(',');
  check(ids(shown.filter((s) => s.id !== 'home')) === ids(expected.filter((s) => s.id !== 'home')), name, 'phone sections', { shown: ids(shown), expected: ids(expected), page: process.env.DEBUG ? more : undefined });

  // Each section the persona may use, on phone then desktop.
  for (const vp of [{ width: 390, height: 844 }, { width: 1400, height: 900 }]) {
    await p.setViewportSize(vp);
    for (const s of expected) {
      bad.length = 0;
      await open(p, s.path);
      const t = await textOf(p);
      const where = `${s.path} @${vp.width}`;
      grab(name, where, t);
      check(!/You do not have access to this|Could not load this|Nothing here/.test(t), name, `error state on ${where}`, t.match(/(You do not have access to this|Could not load this|Nothing here)[^\n]*/)?.[0]);
      check(bad.length === 0, name, `API refused on ${where}`, [...new Set(bad)]);
      const add = adds[s.path];
      if (add && new RegExp(`button "${add[0]}( ${add[0]})?"`).test(t)) check(holds(can, add[1], add[2]), name, `"${add[0]}" shown without ${add[1]}.${add[2]} on ${where}`);
    }
  }
  // Detail pages: the first item each list gives this persona, opened as a link would.
  const details = { schools: ['/system/schools', '/schools/'], support: ['/system/users', '/users/'], staff: ['/system/staff', '/staff/'],
    tickets: ['/system/tickets', '/tickets/'], departments: ['/system/departments', '/departments/'], roles: ['/system/roles', '/roles/'],
    hiring: ['/system/openings', '/hiring/'], jobs: ['/system/jobs', '/ai/'], billing: ['/system/invoices', '/billing/invoices/'] };
  await p.setViewportSize({ width: 390, height: 844 });
  for (const s of expected) {
    const d = details[s.id];
    if (!d) continue;
    const list = await call('GET', d[0], { token: tok.access });
    const first = list.status === 200 ? (list.body.items ?? list.body)[0] : null;
    if (!first?.id) continue;
    for (const vp of [{ width: 390, height: 844 }, { width: 1400, height: 900 }]) {
      await p.setViewportSize(vp);
      bad.length = 0;
      await open(p, d[1] + first.id);
      const t = await textOf(p);
      grab(name, `${d[1]}<first> @${vp.width}`, t);
      check(!/You do not have access to this|Could not load this|Nothing here/.test(t), name, `error state on ${d[1]}<first> @${vp.width}`, t.match(/(You do not have access to this|Could not load this|Nothing here)[^\n]*/)?.[0]);
      check(bad.length === 0, name, `API refused on ${d[1]}<first> @${vp.width}`, [...new Set(bad)]);
    }
  }

  // Content drill-down for content personas.
  if (expected.some((s) => s.id === 'curriculum')) {
    for (const path of [`/curriculum/${cur.id}`, `/curriculum/${cur.id}/${g7.id}`, `/curriculum/${cur.id}/${g7.id}/${maths.id}`, `/curriculum/${cur.id}/${g7.id}/${maths.id}/${topic.id}`, `/curriculum/${cur.id}/${g7.id}/${maths.id}/${topic.id}/${lesson.id}`]) {
      const api = path.split('/').length - 2;
      const kinds = ['curriculums', 'grades', 'subjects', 'topics', 'lessons'];
      const ids2 = [cur.id, g7.id, maths.id, topic.id, lesson.id];
      const allowed = (await call('GET', `/system/${kinds[api - 1]}/${ids2[api - 1]}`, { token: tok.access })).status === 200;
      bad.length = 0;
      await open(p, path);
      const t = await textOf(p);
      grab(name, path.replace(/[0-9a-f]{24}/g, '<id>'), t);
      if (allowed) {
        const filesOk = api < 5 && (await call('GET', `/system/${kinds[api - 1]}/${ids2[api - 1]}/files`, { token: tok.access })).status === 200;
        if (api < 5) check(/button "Files/.test(t) === filesOk, name, `Files tab ${filesOk ? 'missing' : 'shown without access'} on ${path}`);
        check(!/You do not have access to this|Could not load this/.test(t), name, `error state on ${path}`);
        check(bad.filter((b) => !b.startsWith('403 GET /system/' + kinds[api - 2])).length === 0, name, `API refused on ${path}`, [...new Set(bad)]);
      } else {
        check(!t.includes('Adding fractions') || api < 4, name, `data shown on refused ${path}`);
      }
    }
    // A curriculum the persona has nothing on must not leak.
    const otherOk = (await call('GET', `/system/curriculums/${other.id}`, { token: tok.access })).status === 200;
    await open(p, `/curriculum/${other.id}`);
    if (!otherOk) check(!(await textOf(p)).includes('Other ' + stamp), name, 'other curriculum name shown though refused');
  }
  // Sections it may not use: no data by URL.
  for (const s of hidden) {
    bad.length = 0;
    await open(p, s.path);
    const t = await textOf(p);
    check(!/Try again/.test(t) || /You do not have access|Nothing here/.test(t), name, `hidden ${s.path} shows a broken page`);
    check(!bad.some((b) => b.startsWith('5')), name, `5xx on hidden ${s.path}`, bad);
  }
  check(errs.length === 0, name, 'page errors', errs);
  console.log(`${name}: ${ids(expected)}`);
  await ctx.close();
}
await browser.close();
if (process.env.BUTTONS) writeFileSync(process.env.BUTTONS, JSON.stringify(buttons, null, 1));
console.log(failures.length ? `\n${failures.length} problems:\n- ` + failures.join('\n- ') : `\nok: ${checks} checks passed`);
process.exit(failures.length ? 1 : 0);
