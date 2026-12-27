// Videos (connector thread, Dec 26): curriculum Files take MP4 and WebM (picker, upload, video icon, no "no text"
// note); a lesson video taken from the web shows "Source: credit, licence, link" under it in Console.
//   Same setup as matrix.mjs (services bada541 or later); run: node test/roles/videos.mjs
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const BASE = process.env.BASE ?? 'http://localhost:8787';
const APP = process.env.APP ?? 'http://localhost:8080';
const ADMIN = process.env.ADMIN ?? '+254700000001';
let fails = 0, passed = 0;
const check = (ok, what, extra) => { if (ok) passed++; else { fails++; console.error('FAIL', what, extra === undefined ? '' : JSON.stringify(extra).slice(0, 700)); } };
async function call(method, path, { token, json } = {}) {
  const headers = {};
  if (token) headers.authorization = `Bearer ${token}`;
  if (json !== undefined) headers['content-type'] = 'application/json';
  const res = await fetch(BASE + path, { method, headers, body: json === undefined ? undefined : JSON.stringify(json) });
  const t = await res.text();
  let body; try { body = t ? JSON.parse(t) : null; } catch { body = t; }
  return { status: res.status, body };
}
const phone = () => '+2547' + String(Math.floor(Math.random() * 1e8)).padStart(8, '0');
async function signIn(p, name) {
  const login = await call('POST', '/auth/login', { json: { phone: p } });
  const v = await call('POST', '/auth/verify', { json: { phone: p, code: login.body.code, device: { name: 'Content', platform: 2 } } });
  if (v.body.next === 'signed_in') return v.body;
  return (await call('POST', '/auth/setup', { token: v.body.setup, json: { name, terms: true, device: { name: 'Content', platform: 2 } } })).body;
}
const admin = await signIn(ADMIN, 'Admin Person');
const A = admin.access;
async function staff(name, role, object) {
  const ph = phone();
  const h = await call('POST', '/system/staff', { token: A, json: { phone: ph, name, title: name } });
  await call('POST', '/system/relations', { token: A, json: { role, scope: 2, object, kind: 0, holder: h.body.id } });
  return { ...(await signIn(ph, name)), id: h.body.id };
}
const latest = async (kind, id) => {
  const vs = (await call('GET', `/system/${kind}/${id}/versions`, { token: A })).body;
  const v = vs.items?.[0]?.version;
  return v ? (await call('GET', `/system/${kind}/${id}/versions/${v}`, { token: A })).body : null;
};


const stamp = Date.now();
const cur = (await call('POST', '/system/curriculums', { token: A, json: { name: 'Content ' + stamp } })).body;
const g7 = (await call('POST', `/system/curriculums/${cur.id}/grades`, { token: A, json: { name: 'Grade 7' } })).body;
const maths = (await call('POST', `/system/grades/${g7.id}/subjects`, { token: A, json: { name: 'Mathematics' } })).body;
const WEBM = readFileSync(process.env.CLIP ?? '/tmp/clip.webm');
const L = (s) => new RegExp(`^${s}( ${s})?$`);
const topic = (await call('POST', `/system/subjects/${maths.id}/topics`, { token: A, json: { name: 'Fractions' } })).body;

const browser = await chromium.launch();
async function as(tok, vp) {
  const ctx = await browser.newContext({ viewport: vp });
  await ctx.addInitScript((t) => {
    if (!sessionStorage.getItem('seeded')) {
      localStorage.setItem('flutter.eduxal.staff.tokens', JSON.stringify(JSON.stringify({ access: t.access, refresh: t.refresh, expires: t.expires })));
      sessionStorage.setItem('seeded', '1');
    }
  }, tok);
  const p = await ctx.newPage();
  const bad = [];
  p.on('response', (r) => { if (r.url().startsWith(BASE) && r.status() >= 400 && r.status() !== 404) bad.push(`${r.status()} ${r.request().method()} ${r.url().slice(BASE.length)}`); });
  p.on('pageerror', (e) => bad.push('pageerror ' + e.message));
  await p.goto(`${APP}/`); await p.waitForTimeout(3500);
  await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  return { p, ctx, bad };
}
const go = async (p, path) => { await p.evaluate((h) => { location.hash = h; }, '#' + path); await p.waitForTimeout(2500); };
const snap = (p) => p.locator('body').ariaSnapshot();
const btn = (p, name) => p.getByRole('button', { name }).first();
const tap = async (p, name) => { await (typeof name === 'string' ? p.getByRole('button', { name, exact: true }).first() : btn(p, name)).click({ timeout: 8000 }); await p.waitForTimeout(900); };
const subject = `/curriculum/${cur.id}/${g7.id}/${maths.id}`;
for (const vp of [{ width: 390, height: 844 }, { width: 1400, height: 900 }]) {
  const w = vp.width;
  const { p, ctx, bad } = await as(admin, vp);
  await go(p, subject);
  await tap(p, /^Files( [0-9]+)?$/);
  const chooser = p.waitForEvent('filechooser', { timeout: 10000 });
  await p.getByRole('button', { name: 'Upload' }).first().click({ timeout: 8000 });
  const fc = await chooser;
  await fc.setFiles({ name: `Clip ${w}.webm`, mimeType: 'video/webm', buffer: WEBM });
  await p.waitForTimeout(2000);
  let t = await snap(p);
  check(/Upload a file/.test(t), `video upload form opens @${w}`, t.slice(0, 500));
  await tap(p, /^Upload$/);
  await p.waitForTimeout(2500);
  t = await snap(p);
  check(new RegExp(`Clip ${w}\\.webm`).test(t), `video listed @${w}`, t.slice(0, 800));
  check(!new RegExp(`Clip ${w}\\.webm[^\\n]*(Scanned|Not read|Could not)`).test(t), `no text-reading note on a video @${w}`, t.match(new RegExp(`[^\\n]*Clip ${w}[^\\n]*`))?.[0]);
  const list = await call('GET', `/system/subjects/${maths.id}/files`, { token: A });
  const f = list.body.items.find((x) => x.name === `Clip ${w}.webm`);
  check(f?.type === 'video/webm', `stored as video/webm @${w}`, f);

  // A lesson video from that file, with where it came from.
  const l = (await call('POST', `/system/topics/${topic.id}/lessons`, { token: A, json: { name: 'Video lesson ' + w } })).body;
  const m = await call('POST', `/system/lessons/${l.id}/media?file=${f.id}&source=${encodeURIComponent('https://www.example.org/clips/red')}&credit=${encodeURIComponent('Jane Doe')}&licence=${encodeURIComponent('CC BY 4.0')}`, { token: A, json: {} });
  check(m.status === 201 && m.body.kind === 'video' && m.body.source?.credit === 'Jane Doe', `media from the file keeps its source @${w}`, m);
  const v = await call('POST', `/system/lessons/${l.id}/versions`, { token: A, json: { content: { title: 'Video lesson', objectives: ['watch'], media: { [m.body.id]: { kind: 'video', type: 'video/webm', size: m.body.size } }, blocks: [{ type: 'video', media: m.body.id, caption: 'A red square' }] } } });
  check(v.status === 201, `version with the video saved @${w}`, v);
  await go(p, '/');
  await go(p, `/curriculum/${cur.id}/${g7.id}/${maths.id}/${topic.id}/${l.id}`);
  await p.waitForTimeout(1500);
  t = await snap(p);
  check(/Source: Jane Doe, CC BY 4\.0, example\.org/.test(t), `source line under the video @${w}`, t.slice(0, 1500));
  // Plays inside the lesson (core LessonPlayer), not in another app.
  await p.getByRole('button', { name: /^Play/ }).first().click({ timeout: 8000 }); await p.waitForTimeout(2500);
  const vid = await p.evaluate(() => { const v = document.querySelector('video'); if (!v) return null; const r = v.getBoundingClientRect(); return { ready: v.readyState, w: r.width, h: r.height, err: v.error?.code ?? null }; });
  check(vid && vid.ready >= 1 && vid.err == null, `video plays in the lesson @${w}`, vid);
  check(vid && vid.h <= vp.height * 0.7 + 2 && vid.w <= vp.width, `video fits the screen @${w}`, vid);
  check(/Pause|Play/.test(await snap(p)), `player controls shown @${w}`);
  check(bad.length === 0, `no failed requests @${w}`, bad);
  await ctx.close();
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
