// Curriculum files through the Console UI (web build), as Admin then as narrow roles:
// upload with a category, see it grouped, rename, delete; reviewers see files without upload/delete.
//   Same setup as matrix.mjs; run: node test/roles/files.mjs
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
const { chromium } = createRequire(import.meta.url)('playwright');

const BASE = process.env.BASE ?? 'http://localhost:8787';
const APP = process.env.APP ?? 'http://localhost:8080';
const ADMIN = process.env.ADMIN ?? '+254700000001';
let fails = 0, passed = 0;
const check = (ok, what, extra) => { if (ok) passed++; else { fails++; console.error('FAIL', what, extra === undefined ? '' : JSON.stringify(extra).slice(0, 400)); } };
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
  const v = await call('POST', '/auth/verify', { json: { phone: p, code: login.body.code, device: { name: 'Files', platform: 2 } } });
  if (v.body.next === 'signed_in') return v.body;
  return (await call('POST', '/auth/setup', { token: v.body.setup, json: { name, terms: true, device: { name: 'Files', platform: 2 } } })).body;
}

const admin = await signIn(ADMIN, 'Admin Person');
const A = admin.access;
const cur = (await call('POST', '/system/curriculums', { token: A, json: { name: 'Src ' + Date.now() } })).body;
const g7 = (await call('POST', `/system/curriculums/${cur.id}/grades`, { token: A, json: { name: 'Grade 7' } })).body;
const maths = (await call('POST', `/system/grades/${g7.id}/subjects`, { token: A, json: { name: 'Mathematics' } })).body;
// A syllabus on the curriculum, to show as inherited on the subject.
const up = await fetch(`${BASE}/system/curriculums/${cur.id}/files?name=Syllabus.txt&kind=2`, { method: 'POST', headers: { authorization: `Bearer ${A}`, 'content-type': 'text/plain' }, body: 'Grade 7 syllabus' });
check(up.status === 201, 'seed syllabus upload', up.status);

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
  p.on('response', (r) => { if (r.url().startsWith(BASE) && (r.status() === 403 || r.status() >= 500)) bad.push(`${r.status()} ${r.url().slice(BASE.length)}`); });
  await p.goto(`${APP}/`); await p.waitForTimeout(3500);
  await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  return { p, ctx, bad };
}
const go = async (p, path) => { await p.evaluate((h) => { location.hash = h; }, '#' + path); await p.waitForTimeout(2500); };
const snap = (p) => p.locator('body').ariaSnapshot();
const tap = async (p, name) => { await p.getByRole('button', { name }).first().click({ timeout: 8000 }); await p.waitForTimeout(1500); };
const subject = `/curriculum/${cur.id}/${g7.id}/${maths.id}`;

for (const vp of [{ width: 390, height: 844 }, { width: 1400, height: 900 }]) {
  const w = vp.width;
  const { p, ctx, bad } = await as(admin, vp);
  await go(p, subject);
  await tap(p, /^Files( [0-9]+)?$/);
  let t = await snap(p);
  check(/Syllabus\.txt/.test(t) && /from Src/.test(t), `inherited syllabus shown with its level @${w}`, t.slice(0, 600));
  // Upload through the + speed dial and the file picker.
  await tap(p, /^Add( Add)?$/);
  const fab = p.getByRole('button', { name: 'Upload a file' }).first();
  if (!(await fab.isVisible().catch(() => false))) { await p.screenshot({ path: `/tmp/look/files-fab-${w}.png` }); }
  const chooser = p.waitForEvent('filechooser', { timeout: 10000 });
  await fab.click({ timeout: 8000 });
  const fc = await chooser;
  await fc.setFiles({ name: `Past paper ${w}.pdf`, mimeType: 'application/pdf', buffer: Buffer.from('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF') });
  await p.waitForTimeout(2000);
  t = await snap(p);
  check(/Upload a file/.test(t) && /Category/.test(t) && /To Mathematics/.test(t), `upload form opens @${w}`, t.slice(0, 500));
  await p.screenshot({ path: `/tmp/look/files-form-${w}.png` });
  // The name suggests a past paper, so the category is guessed; pick it anyway to drive the chips.
  if (process.env.DUMP) console.log(t);
  await p.getByRole('checkbox', { name: /Questions and past papers/ }).or(p.getByRole('radio', { name: /Questions and past papers/ })).or(p.getByRole('button', { name: /Questions and past papers/ })).last().click({ timeout: 5000 });
  await p.waitForTimeout(400);
  await tap(p, /^Upload$/);
  await p.waitForTimeout(2000);
  t = await snap(p);
  check(new RegExp(`Past paper ${w}\\.pdf`).test(t), `uploaded file listed @${w}`, t.slice(0, 800));
  check(/QUESTIONS AND PAST PAPERS/i.test(t), `grouped under its category @${w}`);
  await p.screenshot({ path: `/tmp/look/files-list-${w}.png` });
  const list = await call('GET', `/system/subjects/${maths.id}/files`, { token: A });
  const mine = list.body.items.find((f) => f.name === `Past paper ${w}.pdf`);
  check(mine && mine.kind === 1 && mine.type === 'application/pdf', `stored with category 1 and PDF type @${w}`, mine);
  check(bad.length === 0, `no API refusals for Admin @${w}`, bad);
  await ctx.close();
}

// Rename and delete via the API-checked UI (phone).
{
  const { p, ctx } = await as(admin, { width: 390, height: 844 });
  await go(p, subject);
  await tap(p, /^Files( [0-9]+)?$/);
  const row = p.getByRole('button', { name: /More actions/ });
  const n = await row.count();
  check(n >= 3, 'each file has a ⋯ menu', n);
  await row.first().click(); await p.waitForTimeout(800);
  await p.getByText('Rename or change category').last().click(); await p.waitForTimeout(1200);
  check(/Edit file/.test(await snap(p)), 'edit sheet opens');
  const box = p.getByRole('textbox').first();
  await box.fill('Renamed paper.pdf'); await p.waitForTimeout(300);
  await tap(p, /^Save$/);
  await p.waitForTimeout(1500);
  check(/Renamed paper\.pdf/.test(await snap(p)), 'renamed file shows the new name');
  const before = (await call('GET', `/system/subjects/${maths.id}/files`, { token: A })).body.items.map((f) => f.name);
  await p.getByRole('button', { name: /More actions/ }).first().click(); await p.waitForTimeout(800);
  await p.getByRole('menuitem', { name: /^Delete$/ }).or(p.getByRole('button', { name: /^Delete$/ })).first().click(); await p.waitForTimeout(1200);
  const asked = (await snap(p)).match(/Delete (.+)\?/)?.[1];
  await tap(p, /^Delete$/);
  await p.waitForTimeout(1500);
  const after = (await call('GET', `/system/subjects/${maths.id}/files`, { token: A })).body.items.map((f) => f.name);
  check(asked && before.includes(asked) && !after.includes(asked) && after.length === before.length - 1 && after.includes('Syllabus.txt'), 'deleted file is gone, others stay', { asked, before, after });
  await ctx.close();
}

// Narrow roles: reviewer sees files on its subject but cannot upload, rename or delete; a viewer the same;
// a curriculum head may upload.
async function staffWith(role, scope, object, name, rel) {
  const ph = phone();
  const h = await call('POST', '/system/staff', { token: A, json: { phone: ph, name, title: name } });
  if (role) await call('POST', '/system/relations', { token: A, json: { role, scope, object, kind: 0, holder: h.body.id } });
  if (rel) await call('PUT', `/system/curriculums/${rel}/members/${h.body.id}`, { token: A, json: { relationship: 1 } });
  return signIn(ph, name);
}
const people = {
  reviewer: [await staffWith('000000000000000000000004', 2, maths.id, 'Rev Files'), false],
  author: [await staffWith('000000000000000000000003', 2, maths.id, 'Auth Files'), true],
  head: [await staffWith(null, 0, null, 'Head Files', cur.id), true],
};
for (const [who, [tok, mayUpload]] of Object.entries(people)) {
  const { p, ctx, bad } = await as(tok, { width: 390, height: 844 });
  await go(p, subject);
  const t0 = await snap(p);
  const seesTab = /button "Files/.test(t0);
  const can = (await call('GET', '/system/me', { token: tok.access })).body.can;
  const holdsView = (can.files?.view ?? []).length > 0;
  check(seesTab === holdsView, `${who}: Files tab shown iff files.view`, { seesTab, holdsView });
  if (seesTab) {
    await tap(p, /^Files( [0-9]+)?$/);
    const t = await snap(p);
    const api = (await call('GET', `/system/subjects/${maths.id}/files`, { token: tok.access })).body.items ?? [];
    check(api.every((f) => t.includes(f.name)), `${who}: lists every file the API gives it`, api.map((f) => f.name));
    await p.getByRole('button', { name: /^Add( Add)?$/ }).first().click({ timeout: 3000 }).catch(() => {});
    await p.waitForTimeout(800);
    const fabShown = await p.getByRole('button', { name: 'Upload a file' }).count();
    // Start again from the page, with no dial open.
    await go(p, '/curriculum'); await go(p, subject); await tap(p, /^Files( [0-9]+)?$/);
    check((fabShown > 0) === mayUpload, `${who}: upload button ${mayUpload ? 'shown' : 'hidden'}`, { fabShown });
    const del = p.getByRole('button', { name: /More actions/ }).first();
    const canEditAny = (can.files?.delete ?? []).length + (can.files?.rename ?? []).length > 0;
    check((await del.count()) > 0 === canEditAny, `${who}: ⋯ only with rename or delete`, { canEditAny });
    if (await del.count()) {
      await del.click(); await p.waitForTimeout(600);
      const items = await p.getByRole('menuitem').allInnerTexts().catch(() => []);
      const menu = (await snap(p));
      const canDelete = (can.files?.delete ?? []).length > 0;
      const shows = (await p.getByText('Delete', { exact: true }).count()) > 0;
      check(shows === canDelete, `${who}: Delete only with files.delete`, { canDelete, shows });
      await p.keyboard.press('Escape');
    }
  }
  check(bad.length === 0, `${who}: no API refusals`, bad);
  await ctx.close();
}
await browser.close();
console.log(fails ? `${fails} failed, ${passed} passed` : `ok: ${passed} checks passed`);
process.exit(fails ? 1 : 0);
