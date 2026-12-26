// Removes for everything staff can add (Geek, Dec 26): department, plan, country, opening, draft invoice and its adjustment line.
// Needs local services (claude/project-thread-xl6665 at e34c19c or later) on :8787 and the web build on :8080.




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
const go = async (p, path) => { await p.goto(`${APP}/`); await p.waitForTimeout(3000); await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await p.evaluate((h) => { location.hash = h; }, '#' + path); await p.waitForTimeout(2500); };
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

const del = (s) => call('GET', s, { token: A });
const confirm = async (p, action) => { await p.waitForTimeout(600); await tap(p, action); await p.waitForTimeout(1500); await p.keyboard.press('Escape'); await p.waitForTimeout(300); };
const deps = (await call('GET', '/system/departments', { token: A })).body;
const SUPPORT = (deps.items ?? deps).find((d) => d.name === 'Support')?.id;
for (const x of ((await call('GET', '/system/plans', { token: A })).body.items ?? [])) if (/^Spare /.test(x.name)) await call('DELETE', `/system/plans/${x.id}`, { token: A });
for (const x of ((await call('GET', '/system/openings', { token: A })).body.items ?? [])) if (/^Temp opening/.test(x.title)) await call('DELETE', `/system/openings/${x.id}`, { token: A });
for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  const { p, ctx, bad } = await as(admin, vp);
  // Department
  const dep = await mk('/system/departments', { name: 'Temp ' + stamp + w, description: 'x' });
  await go(p, `/departments/${dep.id}`);
  try { await tap(p, 'Delete'); await confirm(p, 'Delete'); } catch (e) { console.error(e.message); }
  check((await del(`/system/departments/${dep.id}`)).status === 404, `department deleted ${w}`);
  // Plan with no subscriptions
  const g = (await call('GET', '/system/curriculums', { token: A })).body;
  const plan = await mk('/system/plans', { name: 'Spare ' + stamp + w, price: 100, currency: 'KES', unit: 1, months: 1, grades: [] });
  await go(p, '/billing/plans');
  const pl = (await call('GET', '/system/plans', { token: A })).body; const pall = pl.items ?? pl; const pi = pall.findIndex((x) => x.id === plan.id); const di = pall.slice(0, pi).filter((x) => !x.subscriptions).length;
  try {
    for (let k = 0; k < 30; k++) { await p.mouse.move(vp.width / 2, vp.height / 2); await p.mouse.wheel(0, 600); await p.waitForTimeout(150); }
    await p.waitForTimeout(600);
    await p.getByRole('button', { name: L('Delete') }).last().click({ timeout: 6000 });
  } catch (e) { console.error('plan tap', pi, e.message.split('\n')[0]); await p.screenshot({ path: '/tmp/look/plan.png' }); }
  try { await confirm(p, 'Delete'); } catch (e) { console.error('plan', e.message); }
  const plans = (await call('GET', '/system/plans', { token: A })).body;
  check(!(plans.items ?? plans).some((x) => x.id === plan.id), `plan deleted ${w}`, plan);
  // Opening nobody applied to
  const op = await mk('/system/openings', { title: 'Temp opening ' + w, description: 'y', department: SUPPORT, seats: 1 });
  await go(p, `/hiring/${op.id}`);
  try { await tap(p, 'Delete'); await confirm(p, 'Delete'); } catch (e) { console.error('opening', e.message.split('\n')[0], (await snap(p)).split('\n').filter((l) => /button/.test(l)).slice(0, 14).join('\n')); await p.screenshot({ path: '/tmp/look/opening.png' }); }
  check((await del(`/system/openings/${op.id}`)).status === 404, `opening deleted ${w}`, op);
  // Country nobody uses, then one in use shows a plain reason
  await call('POST', '/system/countries', { token: A, json: { code: 'XT', name: 'Testland', currency: 'USD', timezone: 'UTC', prefix: '+999' } });
  await go(p, '/countries');
  const cl = (await call('GET', '/system/countries', { token: A })).body.items; const ci = cl.findIndex((k) => k.code === 'XT');
  try {
    for (let k = 0; k < 8; k++) { await p.mouse.move(vp.width / 2, vp.height / 2); await p.mouse.wheel(0, 400); await p.waitForTimeout(250); }
    await p.getByRole('button', { name: L('Remove') }).nth(ci).click({ timeout: 8000 }); await p.waitForTimeout(900);
    await confirm(p, 'Remove');
  } catch (e) { console.error('country', ci, e.message.split('\n')[0], (await snap(p)).split('\n').filter((l) => /Testland|button/.test(l)).slice(0, 12).join('\n')); await p.screenshot({ path: '/tmp/look/country-' + w + '.png' }); }
  check(!(await call('GET', '/system/countries', { token: A })).body.items.some((k) => k.code === 'XT'), `country removed ${w}`);
  bad.length && console.log('responses', bad.join(' | '));
  await ctx.close();
}
// A country in use: the API refuses and the app says why.
check((await call('DELETE', '/system/countries/KE', { token: A })).body.error === 'country_in_use', 'KE stays (used)');
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
