// Deleting curriculum nodes and lessons (contents prompt, typed name, retire vs delete, in use). Same setup as matrix.mjs.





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
  const cur = await mk('/system/curriculums', { name: `Del ${w} ${stamp}` });
  const g = await mk(`/system/curriculums/${cur.id}/grades`, { name: 'Grade 1' });
  const s = await mk(`/system/grades/${g.id}/subjects`, { name: 'Science' });
  const t = await mk(`/system/subjects/${s.id}/topics`, { name: `Junk topic ${w}` });
  const l1 = await mk(`/system/topics/${t.id}/lessons`, { name: 'Junk one', minutes: 10 });
  await mk(`/system/topics/${t.id}/lessons`, { name: 'Junk two', minutes: 10 });
  const q = await call('POST', `/system/lessons/${l1.id}/questions`, { token: A, json: { kind: 0, difficulty: 1, content: { stem: 'What is 1 + 1?', parts: [{ marks: 1, options: ['1', '2'], answer: 1, rubric: [{ point: 'Picks 2', marks: 1 }] }] } } });
  check(q.status < 300, `question made ${w}`, q.body);
  const t2 = await mk(`/system/subjects/${s.id}/topics`, { name: `Keep topic ${w}` });
  const l3 = await mk(`/system/topics/${t2.id}/lessons`, { name: 'Demo lesson', minutes: 10 });
  const l4 = await mk(`/system/topics/${t2.id}/lessons`, { name: 'Old lesson', minutes: 10 });

  const { p, ctx, bad } = await as(admin, vp);
  const open0 = async (p, label) => { const m = p.getByRole('button', { name: L('More') }); if (!(await p.getByRole('button', { name: L(label) }).count()) && (await m.count())) { await m.first().click(); await p.waitForTimeout(800); } await tap(p, label); };
  // 1) A topic with lessons inside: the prompt lists them and wants the name typed.
  await go(p, `/curriculum/${cur.id}/${g.id}/${s.id}/${t.id}`);
  await open0(p, 'Delete'); await p.waitForTimeout(600);
  if (process.env.SHOTDEL) await p.screenshot({ path: `/tmp/look/del-${w}.png` });
  await confirmTyped(p, t.name, ['2 lessons', '1 question', 'cannot be undone', `To confirm, type its name: ${t.name}`]);
  await tap(p, 'Delete');
  check((await snap(p)).includes('Enter its name'), `empty name refused ${w}`);
  await type(p, t.name, 'Junk');
  await tap(p, 'Delete');
  check((await snap(p)).includes('Type the name exactly'), `wrong name refused ${w}`);
  check((await get(`/system/topics/${t.id}`)) === 200, `topic still there before typing ${w}`);
  { const b = p.getByRole('textbox').last(); await b.click(); await p.waitForTimeout(400); await p.keyboard.press('ControlOrMeta+a'); await p.keyboard.insertText(t.name); await p.waitForTimeout(300); }
  await tap(p, 'Delete'); await p.waitForTimeout(1500);
  check((await get(`/system/topics/${t.id}`)) === 404, `topic deleted ${w}`);
  check((await get(`/system/lessons/${l1.id}`)) === 404, `its lessons deleted ${w}`);
  check((await get(`/system/topics/${t2.id}`)) === 200, `other topic kept ${w}`);

  // 2) Lesson page: Retire keeps it (status 3); Delete removes it for good.
  await go(p, `/curriculum/${cur.id}/${g.id}/${s.id}/${t2.id}/${l4.id}`);
  const more = p.getByRole('button', { name: L('More') });
  const open = async (label) => { if (!(await p.getByRole('button', { name: L(label) }).count()) && (await more.count())) { await more.first().click(); await p.waitForTimeout(800); } await tap(p, label); };
  await open('Retire');
  await tap(p, 'Retire'); await p.waitForTimeout(1200);
  const r4 = await call('GET', `/system/lessons/${l4.id}`, { token: A });
  check(r4.status === 200 && r4.body.status === 3, `lesson retired, not deleted ${w}`, r4);
  await go(p, `/curriculum/${cur.id}/${g.id}/${s.id}/${t2.id}/${l3.id}`);
  await open('Delete');
  await confirmTyped(p, 'Demo lesson', ['Delete Demo lesson for good?', 'retire it instead']);
  await type(p, 'Demo lesson', 'Demo lesson');
  await tap(p, 'Delete'); await p.waitForTimeout(2000);
  check((await get(`/system/lessons/${l3.id}`)) === 404, `lesson deleted ${w}`);
  check(p.url().endsWith(`/${t2.id}`), `back on the topic ${w}`, p.url());

  // 3) An empty node: a plain confirm, no typing.
  const e = await mk(`/system/subjects/${s.id}/topics`, { name: `Empty ${w}` });
  await go(p, `/curriculum/${cur.id}/${g.id}/${s.id}/${e.id}`);
  await open('Delete');
  const se = await snap(p);
  check(se.includes('Nothing is inside it') && !se.includes('To confirm'), `empty topic: plain confirm ${w}`);
  await tap(p, 'Delete'); await p.waitForTimeout(1500);
  check((await get(`/system/topics/${e.id}`)) === 404, `empty topic deleted ${w}`);

  // 4) A plan bundles the grade: no longer a block, but the prompt says the plan loses it.
  const plan = await call('POST', '/system/plans', { token: A, json: { name: `Plan ${w} ${stamp}`, price: 100, currency: 'KES', unit: 0, months: 12, grades: [g.id] } });
  check(plan.status < 300, 'plan made', plan.body);
  await go(p, `/curriculum/${cur.id}/${g.id}`);
  await open0(p, 'Delete'); await p.waitForTimeout(600);
  const sb = await snap(p);
  check(sb.includes('Delete Grade 1 for good?') && sb.includes('1 plan lose the deleted grades'), `plan warned, not blocked ${w}`, sb.split('\n').filter((l) => /text|heading/.test(l)).slice(-12).join('\n'));
  await tap(p, 'Cancel');
  check((await get(`/system/grades/${g.id}`)) === 200, `grade kept after cancel ${w}`);
  check(bad.filter((b) => !/^409/.test(b)).length === 0, `no API errors ${w}`, bad);
  await ctx.close();
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
