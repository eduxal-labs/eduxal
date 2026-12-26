// Exam papers and grading (Geek, Dec 26; design/exam-settings.md, design/exams-api.md): a subject created with
// paper rows (one from term 3); the curriculum's Grading tab; Papers tab weights; a subject's own scale; editing
// the subject removes a paper; a subject without papers is one undivided exam. Phone and desktop.
//   Same setup as matrix.mjs (services 4ca3692 or later); run: node test/roles/exams.mjs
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
const L = (s) => new RegExp(`^${s}( ${s})?$`);
const formats = async (id) => (await call('GET', `/system/subjects/${id}/formats`, { token: A })).body;
const bands = async (lvl, id) => (await call('GET', `/system/${lvl}/${id}/bands`, { token: A })).body;
const subjectId = async (name) => (await call('GET', `/system/grades/${g7.id}/subjects`, { token: A })).body.items.find((s) => s.name === name)?.id;

for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  const { p, ctx, bad } = await as(admin, vp);
  // ---- curriculum Grading tab ----
  await go(p, `/curriculum/${cur.id}`);
  await tap(p, /^Grading/);
  let t = await snap(p);
  check(/No grading scale yet/.test(t), `empty curriculum scale @${w}`, t.slice(0, 700));
  if (process.env.DUMP) console.log(t);
  await tap(p, /Add a grade/);
  await type(p, 'A-', 'A');
  await type(p, '75', '80');
  await type(p, '79.99', '100');
  await type(p, '11', '12');
  await tap(p, 'Add');
  await p.waitForTimeout(1200);
  await p.getByRole('button', { name: /Add a grade|^Add( Add)?$/ }).last().click({ timeout: 8000 }).catch(() => {});
  await p.waitForTimeout(900);
  await type(p, 'A-', 'B');
  await type(p, '75', '60');
  await type(p, '79.99', '79.99');
  await type(p, '11', '9');
  await tap(p, 'Add');
  await p.waitForTimeout(1500);
  let cb = await bands('curriculums', cur.id);
  check(cb.items?.length === 2 && cb.items[0].label === 'A' && cb.items[1].max === 7999, `curriculum scale saved best first @${w}`, cb);
  t = await snap(p);
  check(/80–100 · 12 points/.test(t) && /60–79\.99 · 9 points/.test(t), `scale rows shown @${w}`, t.slice(0, 900));

  // ---- a subject with papers, through the form ----
  await go(p, `/curriculum/${cur.id}/${g7.id}`);
  const sname = 'Kiswahili ' + w;
  await tap(p, /^Add/);
  await p.waitForTimeout(600);
  t = await snap(p);
  check(/Add a subject/.test(t) && /Curriculum scale/.test(t) && /one undivided exam/.test(t), `subject form has papers and grading @${w}`, t.slice(0, 900));
  await type(p, 'Mathematics', sname);
  await tap(p, /Add a paper/);
  await type(p, /^Code/, 'P1', 0); await type(p, /^Name/, 'Insha', 0); await type(p, /^Marks/, '60', 0); await type(p, /^Weight/, '50', 0);
  {
    const dd = p.getByRole('button', { name: /From term/ }).or(p.getByRole('combobox', { name: /From term/ })).first();
    await dd.scrollIntoViewIfNeeded().catch(() => {}); await dd.click(); await p.waitForTimeout(700);
    await p.getByRole('option', { name: 'Term 3' }).or(p.getByRole('menuitem', { name: 'Term 3' })).or(p.getByRole('button', { name: 'Term 3' })).last().click(); await p.waitForTimeout(600);
  }
  await tap(p, /Add a paper/); // copies term 3 from the row above
  await type(p, /^Code/, 'P2', 1); await type(p, /^Name/, 'Fasihi', 1); await type(p, /^Marks/, '80', 1); await type(p, /^Weight/, '50', 1);
  await p.getByRole('button', { name: L('Add') }).last().click(); await p.waitForTimeout(2000);
  const sid = await subjectId(sname);
  let fs = sid && (await formats(sid));
  check(fs?.items?.length === 2 && fs.items.every((f) => f.term === 3) && fs.weight === 100, `subject created with two papers from term 3 (second row copied the term) @${w}`, fs);
  let sb = sid && (await bands('subjects', sid));
  check(sb?.own === false && sb.items.length === 2, `subject uses the curriculum scale @${w}`, sb);

  // ---- subject page: Papers and Grading ----
  await go(p, `/curriculum/${cur.id}/${g7.id}/${sid}`);
  await tap(p, /^Papers/);
  t = await snap(p);
  check(/P1 · Insha/.test(t) && /80 marks · 50% · from term 3/.test(t) && /Weights add up to 100%/.test(t), `papers tab rows and weights @${w}`, t.slice(0, 900));
  await p.getByRole('group', { name: /^P2 · Fasihi/ }).first().click({ position: { x: 30, y: 15 } }); await p.waitForTimeout(900);
  { // the edit form's fields are named by their values once filled: Weight % is the fourth box
    // The Weight % box sits just under its label (the text that ends with "Weight %").
    const lab = await p.getByText(/Weight %$/).last().boundingBox();
    await p.mouse.click(lab.x + 40, lab.y + lab.height + 22); await p.waitForTimeout(400); await p.keyboard.press('Control+A'); await p.keyboard.insertText('40'); await p.waitForTimeout(300);
  }
  await tap(p, 'Save'); await p.waitForTimeout(1500);
  t = await snap(p);
  check(/Weights add up to 90% from term 3; they should make 100%/.test(t), `weights warning @${w}`, t.slice(0, 900));
  await tap(p, /^Grading/);
  t = await snap(p);
  check(new RegExp(`Uses the Content ${stamp} scale`).test(t) && /80–100/.test(t), `subject shows the curriculum scale @${w}`, t.slice(0, 900));
  await tap(p, /Give it its own scale/);
  await tap(p, 'Change'); await p.waitForTimeout(1500);
  sb = await bands('subjects', sid);
  check(sb.own === true && sb.items.length === 2, `own scale copied @${w}`, sb);
  t = await snap(p);
  check(/Uses its own scale/.test(t), `own scale shown @${w}`, t.slice(0, 600));

  // ---- edit the subject: remove P2 ----
  await go(p, `/curriculum/${cur.id}/${g7.id}/${sid}`);
  await tap(p, L('Edit'));
  await p.waitForTimeout(1200);
  t = await snap(p);
  check(/Edit subject/.test(t) && /Own scale/.test(t), `edit form @${w}`, t.slice(0, 600));
  await p.getByRole('button', { name: /Remove this paper/ }).nth(1).click(); await p.waitForTimeout(500);
  await tap(p, 'Save'); await p.waitForTimeout(2000);
  fs = await formats(sid);
  check(fs.items.filter((f) => f.status === 0).length === 1 && fs.items[0].code === 'P1', `paper removed from the edit form @${w}`, fs);

  // ---- a subject with no papers ----
  const plain = (await call('POST', `/system/grades/${g7.id}/subjects`, { token: A, json: { name: 'Plain ' + w } })).body;
  await go(p, `/curriculum/${cur.id}/${g7.id}/${plain.id}`);
  await tap(p, /^Papers/);
  check(/One exam, not split into papers/.test(await snap(p)), `no papers = one undivided exam @${w}`);
  check(bad.length === 0, `no failed requests @${w}`, bad);
  // Clean the curriculum scale for the next width.
  for (const b of cb.items) await call('DELETE', `/system/bands/${b.id}`, { token: A });
  await ctx.close();
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
