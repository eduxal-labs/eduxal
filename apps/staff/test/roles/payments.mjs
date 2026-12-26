// A school's payment setup (channels) on the school page. Seed two channels into local D1 first (see README). Writes answer 503 locally (no school worker), so the error path is checked.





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

const SCHOOL = process.env.SCHOOL ?? '6b264817235e8ec329859f5c';
async function hire(name, roleId) {
  const ph = phone();
  const h = await call('POST', '/system/staff', { token: A, json: { phone: ph, name, title: name } });
  await call('POST', '/system/relations', { token: A, json: { role: roleId, scope: 5, object: '000000000000000000000000', kind: 0, holder: h.body.id } });
  return signIn(ph, name);
}
const finance = await hire('Fay Finance', '000000000000000000000009');
const support = await hire('Sam Support', '000000000000000000000008');
for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  {
    const { p, ctx } = await as(admin, vp);
    await go(p, `/schools/${SCHOOL}`);
    for (let k = 0; k < 6; k++) { await p.mouse.move(vp.width - 150, vp.height / 2); await p.mouse.wheel(0, 400); await p.waitForTimeout(300); }
    let s = await snap(p);
    check(s.includes('Payments') && s.includes('School fees') && s.includes('Canteen till'), `admin sees channels ${w}`);
    check(s.includes('M-Pesa Paybill 400200 · Account: Admission number · Keys set') && s.includes('Main'), `paybill row ${w}`);
    check(s.includes('M-Pesa Till 5123456') && s.includes('Pending'), `till row ${w}`);
    if (process.env.SHOTPAY) await p.screenshot({ path: `/tmp/look/pay-${w}.png` });
    await p.getByRole('button', { name: L('Add') }).last().click({ timeout: 8000 }); await p.waitForTimeout(900);
    s = await snap(p);
    for (const f of ['Number', 'Name parents see', 'Account to type', 'Consumer key', 'Consumer secret', 'Passkey', 'Make it the main one']) check(s.includes(f), `add form has ${f} ${w}`);
    await tap(p, 'Add');
    check((await snap(p)).includes('Enter number'), `add needs fields ${w}`);
    await tap(p, 'Cancel');
    // The till's ⋯: activate (refused locally: 503, shown as a toast), plus the other actions.
    await p.getByRole('button', { name: L('More') }).last().click(); await p.waitForTimeout(800);
    s = await snap(p);
    for (const a of ['Edit', 'Main', 'Activate', 'Disable', 'Keys', 'Remove']) check(s.includes(a), `till menu has ${a} ${w}`);
    const seen = []; p.on('response', (r) => { if (r.request().method() === 'PATCH') seen.push(r.status()); });
    await p.getByRole('menuitem', { name: 'Activate' }).or(p.getByRole('button', { name: 'Activate', exact: true })).first().click(); await p.waitForTimeout(1200);
    { const t = await snap(p); check(t.includes("The school can't be reached right now"), `write error shown ${w}`, seen); }
    await ctx.close();
  }
  {
    const { p, ctx } = await as(finance, vp);
    await go(p, `/schools/${SCHOOL}`);
    for (let k = 0; k < 6; k++) { await p.mouse.move(vp.width - 150, vp.height / 2); await p.mouse.wheel(0, 400); await p.waitForTimeout(300); }
    const s = await snap(p);
    { const pay = s.slice(s.indexOf('group "Payments"')); const sec = pay.slice(0, pay.indexOf('\n    - group', 10) > 0 ? pay.indexOf('\n    - group', 10) : undefined); check(s.includes('Canteen till') && !/button "Add/.test(sec), `finance sees, cannot add ${w}`, sec.slice(0, 400)); }
    await p.getByRole('button', { name: L('More') }).last().click(); await p.waitForTimeout(800);
    const m = await snap(p);
    check(m.includes('Activate') && !m.includes('Replace keys') && !m.includes('Remove'), `finance menu limited ${w}`);
    await ctx.close();
  }
  {
    const { p, ctx } = await as(support, vp);
    await go(p, `/schools/${SCHOOL}`);
    await p.waitForTimeout(1000);
    check(!(await snap(p)).includes('Canteen till'), `support sees no payments ${w}`);
    await ctx.close();
  }
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
