// A curriculum's own student number (identifier + numeric) in the curriculum form. Same setup as matrix.mjs.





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


const get = async (path) => (await call('GET', path, { token: A })).status;
const stamp = Date.now();
const mk = async (path, json) => (await call('POST', path, { token: A, json })).body;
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
// Tips repeat their label in their name ("Delete Delete"), so match the label once or twice.
const L = (s) => { const e = s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); return new RegExp(`^${e}( ${e})?$`); };
const tap = async (p, name) => { await btn(p, typeof name === 'string' ? L(name) : name).click({ timeout: 8000 }); await p.waitForTimeout(900); };
const box = (p, name) => p.getByRole('textbox', { name }).first();
// Click the field, let Flutter focus (and scroll to) it, then type into whatever has focus.
const type = async (p, name, text, nth = 0) => {
  const b = p.getByRole('textbox', { name }).nth(nth);
  if (process.env.SHOT) await p.screenshot({ path: `/tmp/look/type-${String(name).replace(/\W/g, '')}-${nth}.png` });
  if (!(await b.count())) {
    await p.screenshot({ path: '/tmp/look/type-missing.png' });
    console.error('missing', name, nth, (await snap(p)).split('\n').filter((l) => /textbox|text:/.test(l)).slice(-40).join('\n'));
  }
  const h = await b.elementHandle({ timeout: 8000 }).catch(() => null);
  for (let i = 0; i < 4; i++) {
    await b.scrollIntoViewIfNeeded().catch(() => {});
    // Flutter scrolls its own views: wheel the field into view when it is outside the viewport.
    for (let k = 0; k < 12; k++) {
      const r = await b.boundingBox({ timeout: 5000 });
      const vh = p.viewportSize().height;
      if (r && r.y > 60 && r.y + Math.min(r.height, 40) < vh - 20) break;
      await p.mouse.move(p.viewportSize().width / 2, vh / 2);
      await p.mouse.wheel(0, r && r.y < 60 ? -250 : 250);
      await p.waitForTimeout(250);
    }
    try { await b.click({ timeout: 5000 }); } catch (e) { await p.screenshot({ path: '/tmp/look/type-fail.png' }); console.error('box', JSON.stringify(await b.boundingBox()), await b.evaluate((e) => e.outerHTML.slice(0, 200))); throw e; }
    await p.waitForTimeout(350 + i * 300);
    await p.keyboard.press('ControlOrMeta+a');
    await p.keyboard.insertText(text);
    await p.waitForTimeout(300);
    // A hint-named field ("Option A") loses that name once it has text, so check through the handle.
    if (((await h?.inputValue().catch(() => '')) ?? '').replace(/\s+/g, ' ') === text.replace(/\s+/g, ' ')) return;
    if (!(await b.count())) return;
  }
  throw new Error(`could not type into ${name} #${nth}`);
};
const confirmTyped = async (p, name, extra = []) => {
  const s = await snap(p);
  for (const e of extra) check(s.includes(e), `prompt says ${e}`, s.split('\n').filter((l) => /text|heading/.test(l)).slice(-20).join('\n'));
  return s;
};

for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  const name = `Ident ${w} ${stamp}`;
  const { p, ctx, bad } = await as(admin, vp);
  await go(p, '/curriculum');
  await tap(p, 'Add a curriculum');
  await type(p, 'CBC', name);
  const sw = p.getByRole('switch', { name: /Students need a curriculum number/ }).or(p.getByRole('checkbox', { name: /Students need a curriculum number/ })).first();
  check(!(await p.getByRole('textbox', { name: 'Assessment number' }).count()), `no number fields while off ${w}`);
  await sw.click(); await p.waitForTimeout(700);
  await tap(p, 'Add curriculum');
  check((await snap(p)).includes("Enter what it's called"), `label required ${w}`);
  await type(p, 'Assessment number', 'Learner number');
  await p.getByRole('button', { name: /^Text/ }).or(p.getByRole('checkbox', { name: /^Text/ })).first().click(); await p.waitForTimeout(400);
  await tap(p, 'Add curriculum'); await p.waitForTimeout(1500);
  const list = (await call('GET', '/system/curriculums', { token: A })).body.items;
  const c = list.find((x) => x.name === name);
  check(c && c.identifier === 'Learner number' && c.numeric === 0, `saved label + text kind ${w}`, c);
  check(c && (await snap(p)).includes('Learner number'), `row shows the label ${w}`);

  // Edit: change to whole number, then turn it off (asks first) and it is cleared.
  await go(p, `/curriculum/${c.id}`);
  await tap(p, 'Edit curriculum');
  check((await p.getByRole('textbox').filter({ hasText: '' }).count()) > 0, 'form open');
  await p.getByRole('button', { name: /^Whole number/ }).or(p.getByRole('checkbox', { name: /^Whole number/ })).first().click(); await p.waitForTimeout(400);
  await tap(p, 'Update'); await p.waitForTimeout(1500);
  let g = (await call('GET', `/system/curriculums/${c.id}`, { token: A })).body;
  check(g.identifier === 'Learner number' && g.numeric === 1, `edited to whole number ${w}`, g);
  await tap(p, 'Edit curriculum');
  await p.getByRole('switch', { name: /Students need a curriculum number/ }).or(p.getByRole('checkbox', { name: /Students need a curriculum number/ })).first().click(); await p.waitForTimeout(500);
  await tap(p, 'Update'); await p.waitForTimeout(900);
  check((await snap(p)).includes('Stop asking for Learner number?'), `asks before turning off ${w}`);
  if (process.env.SHOTID) await p.screenshot({ path: `/tmp/look/id-${w}.png` });
  await tap(p, 'Stop asking'); await p.waitForTimeout(1500);
  g = (await call('GET', `/system/curriculums/${c.id}`, { token: A })).body;
  check(g.identifier === null, `turned off ${w}`, g);
  check(bad.length === 0, `no API errors ${w}`, bad);
  await ctx.close();
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
