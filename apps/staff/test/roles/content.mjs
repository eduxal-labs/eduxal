// Lesson and question content in the agreed formats (design/content-format.md) through the Console UI (web
// build): lesson blocks with an uploaded image, Markdown + maths preview, a multiple-choice question and a
// structured question with parts, marking points and answer spaces; every save is checked on the API (which
// refuses anything outside the format). Then a reviewer sends a version back and Submit disappears.
//   Same setup as matrix.mjs; run: node test/roles/content.mjs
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

// A 3 × 2 red PNG.
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAIAAAASFvFNAAAAEElEQVR4nGP4z8AAQQxwFgBB0gX7h/C5SAAAAABJRU5ErkJggg==', 'base64');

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
const menu = async (p, opener, item) => { const o = p.getByRole('button', { name: opener }).last(); await o.scrollIntoViewIfNeeded().catch(() => {}); await o.click({ timeout: 8000 }); await p.waitForTimeout(900); await p.getByRole('menuitem', { name: item, exact: true }).or(p.getByRole('button', { name: item, exact: true })).first().click({ timeout: 5000 }); await p.waitForTimeout(900); };

for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  const lesson = (await call('POST', `/system/topics/${topic.id}/lessons`, { token: A, json: { name: `Adding fractions ${w}`, minutes: 40 } })).body;
  const path = `/curriculum/${cur.id}/${g7.id}/${maths.id}/${topic.id}/${lesson.id}`;
  const { p, ctx, bad } = await as(admin, vp);
  await go(p, path);
  // ---- lesson ----
  await tap(p, /Write the lesson|Edit \(saves a new version\)/);
  let t = await snap(p);
  if (process.env.DUMP) console.log(t);
  check(/Edit lesson/.test(t) && /Content/i.test(t), `editor opens @${w}`, t.slice(0, 600));
  await type(p, /^Text/, 'To add $\\frac{1}{2}$ and $\\frac{1}{3}$, use a **common denominator**.\n\n- find the LCM\n- add the tops');
  await menu(p, /^Add a block/, 'Heading');
  await type(p, /^Heading/, 'Introduction');
  // An image block uploads as soon as it is picked.
  const chooser = p.waitForEvent('filechooser', { timeout: 10000 });
  await menu(p, /^Add a block/, 'Image');
  await (await chooser).setFiles({ name: 'pie.png', mimeType: 'image/png', buffer: PNG });
  await p.waitForTimeout(2500);
  await type(p, /^Alt text/, 'A pie cut in sixths');
  await type(p, /^Caption/, 'Sixths of a pie');
  await menu(p, /^Add a block/, 'Note');
  await type(p, /^Note/, 'Never add the **bottoms**.');
  await menu(p, /^Add a block/, 'Worked example');
  await type(p, /^Working/, '$\\frac{1}{2}+\\frac{1}{3}=\\frac{5}{6}$');
  // Move the heading (block 2) to the top through its ⋯ menu.
  { const m = p.getByRole('button', { name: 'More actions' }).nth(1); await m.scrollIntoViewIfNeeded(); await m.click(); await p.waitForTimeout(800); }
  if (process.env.DUMP2) { console.log(await snap(p)); await p.screenshot({ path: '/tmp/look/more.png' }); }
  await p.getByRole('button', { name: 'Move up', exact: true }).first().click(); await p.waitForTimeout(600);
  await tap(p, 'Preview');
  t = await snap(p);
  check(/Introduction/.test(t) && /common denominator/.test(t) && /Never add/.test(t), `preview renders the blocks @${w}`, t.slice(0, 900));
  await p.screenshot({ path: `/tmp/look/content-lesson-preview-${w}.png`, fullPage: true });
  await tap(p, 'Edit');
  await tap(p, 'Save version');
  await p.waitForTimeout(2500);
  const lv = await latest('lessons', lesson.id);
  const c = lv?.content;
  check(c && c.blocks?.map((b) => b.type).join() === 'heading,text,image,note,example', `lesson saved as blocks in order @${w}`, c ?? (await snap(p)).split('\n').filter((l) => !/Submit"$|^- textbox/.test(l)).join('\n').slice(-800));
  const img = c?.blocks?.find((b) => b.type === 'image');
  check(img && c.media?.[img.media]?.type === 'image/png' && c.media[img.media].width === 3 && c.media[img.media].alt === 'A pie cut in sixths' && img.caption === 'Sixths of a pie', `image media + alt + caption @${w}`, c?.media);
  const got = img ? await fetch(`${BASE}/system/lessons/${lesson.id}/media/${img.media}`, { headers: { authorization: `Bearer ${A}` } }) : null;
  check(got?.status === 200, `uploaded image served @${w}`, got?.status);
  t = await snap(p);
  check(/Introduction/.test(t) && /Sixths of a pie/.test(t), `saved lesson shows the new content @${w}`, t.slice(0, 600));
  await p.screenshot({ path: `/tmp/look/content-lesson-${w}.png`, fullPage: true });

  // ---- a multiple-choice question ----
  await go(p, path + '?tab=questions');
  await tap(p, /^Add a question/);
  t = await snap(p);
  if (process.env.DUMP) console.log(t);
  check(/Add a question/.test(t) && (t.match(/textbox "Marks"/g) ?? []).length === 1 && /Total: 1 mark/.test(t), `question editor has no marks field, total from points @${w}`, t.slice(0, 900));
  await type(p, /^Question/, 'What is $\\frac{1}{2}+\\frac{1}{4}$?');
  for (const [i, o] of ['$\\frac{3}{4}$', '$\\frac{2}{6}$', '$\\frac{1}{8}$', '1'].entries()) await type(p, `Option ${'ABCD'[i]}`, o);
  { const r = p.getByRole('radio').first(); await r.scrollIntoViewIfNeeded().catch(() => {}); await r.click(); await p.waitForTimeout(400); }
  await p.screenshot({ path: `/tmp/look/content-mc-${w}.png` });
  t = await snap(p);
  check(/switch "Choices[^"]*" \[checked\]|switch "Choices Learners pick one option"/.test(t), `choices still on after marking the right option @${w}`, t.match(/switch[^\n]*/g));
  await type(p, /^What earns the marks/, 'Option A');
  await tap(p, 'Add question');
  await p.waitForTimeout(2500);
  if (process.env.DUMP3) { console.log(await snap(p)); await p.screenshot({ path: '/tmp/look/afterq.png', fullPage: true }); }
  let qs = (await call('GET', `/system/lessons/${lesson.id}/questions`, { token: A })).body.items;
  check(qs.length === 1 && qs[0].marks === 1, `MC question created, 1 mark @${w}`, qs);
  const q1 = qs[0];
  let qv = await latest('questions', q1.id);
  check(qv?.content?.parts?.length === 1 && qv.content.parts[0].answer === 0 && qv.content.parts[0].options.length === 4 && qv.content.parts[0].space?.[0]?.kind === 'choice', `MC content: one part, answer 0, choice space @${w}`, qv?.content);

  // ---- a structured question with two parts ----
  await p.getByRole('button', { name: /^Close/ }).last().click().catch(() => {}); await p.waitForTimeout(1200);
  await go(p, path + '?tab=questions');
  await tap(p, /^Add a question/);
  await p.getByRole('button', { name: /^Kind/ }).or(p.getByRole('combobox', { name: /Kind/ })).first().click(); await p.waitForTimeout(600);
  await p.getByRole('menuitem', { name: 'Structured' }).or(p.getByRole('option', { name: 'Structured' })).first().click(); await p.waitForTimeout(600);
  await type(p, /^Question/, 'A tank holds $2\\frac{1}{2}$ litres.');
  // One part with choices on (multiple choice default): turn choices off for structured.
  const sw = p.getByRole('switch', { name: /Choices/ }).first();
  if (await sw.isChecked().catch(() => false)) { await sw.click(); await p.waitForTimeout(400); }
  await tap(p, /^Add a part/);
  t = await snap(p);
  check((t.match(/Label/g) ?? []).length >= 2, `two labelled parts after Add a part @${w}`, t.slice(0, 900));
  await type(p, /^Part text/, 'How much is half of it?', 0);
  await type(p, /^Model answer/, '$1\\frac{1}{4}$ litres', 0);
  await type(p, /^Marks/, '2', 0);
  await type(p, /^What earns the marks/, 'Halves $2\\frac{1}{2}$', 0);
  await type(p, /^Also accept/, '1.25\n5/4', 0);
  await type(p, /^Part text/, 'Draw the graph of $y=2x$.', 1);
  const sw2 = p.getByRole('switch', { name: /Choices/ }).nth(1);
  if (await sw2.isChecked().catch(() => false)) { await sw2.click(); await p.waitForTimeout(400); }
  if (process.env.DUMP5) console.log('points', await p.getByRole('textbox', { name: /^What earns the marks/ }).count(), (await snap(p)).split('\n').filter((l) => /textbox "(What|Part|Marks|Also)/.test(l)).join('\n'));
  await type(p, /^What earns the marks/, 'Straight line through the origin', 1);
  if (process.env.DUMP5) { const l = p.getByRole('textbox', { name: /^What earns the marks/ }); console.log('vals', await l.nth(0).inputValue(), '|', await l.nth(1).inputValue(), '|', await l.nth(1).evaluate((e) => e.outerHTML.slice(0, 300))); }
  await p.getByRole('button', { name: 'Add an answer space' }).nth(1).click(); await p.waitForTimeout(800);
  await p.screenshot({ path: `/tmp/look/content-q-editor-${w}.png`, fullPage: true });
  t = await snap(p);
  check(/Total: 3 marks/.test(t), `total follows the marking points @${w}`, t.match(/Total[^\n]*/)?.[0]);
  await tap(p, 'Preview');
  await p.screenshot({ path: `/tmp/look/content-q-preview-${w}.png`, fullPage: true });
  t = await snap(p);
  check(/1\.25/.test(t) && /5\/4/.test(t) && /Straight line/.test(t), `question preview with parts and accepts @${w}`, t.split('\n').filter((l) => /group "|text:/.test(l) && !/Submit/.test(l)).join('\n').slice(-1500));
  await tap(p, 'Edit');
  await tap(p, 'Add question');
  await p.waitForTimeout(2500);
  if (process.env.DUMP4) { console.log((await snap(p)).split('\n').filter((l) => !/Submit"|^- textbox/.test(l)).join('\n').split('Total:')[1]); await p.screenshot({ path: '/tmp/look/afterq2.png', fullPage: true }); }
  qs = (await call('GET', `/system/lessons/${lesson.id}/questions`, { token: A })).body.items;
  const q2 = qs.find((q) => q.id !== q1.id);
  check(q2?.marks === 3 && q2?.kind === 2, `structured question saved, marks 3 from parts @${w}`, q2);
  qv = q2 ? await latest('questions', q2.id) : null;
  const parts = qv?.content?.parts ?? [];
  check(parts.length === 2 && parts[0].label === 'a' && parts[1].label === 'b' && parts[0].rubric[0].accept?.join() === '1.25,5/4' && parts[1].space?.length === 1, `structured content: labels, accepts, space @${w}`, qv?.content);
  check(bad.length === 0, `no failed calls or page errors @${w}`, bad);

  // ---- sent back: the reviewer asks for changes, Submit disappears ----
  if (q2) {
    await call('POST', `/system/questions/${q2.id}/submit`, { token: A, json: {} });
    const rev = await staff('Content Reviewer ' + w, '000000000000000000000004', maths.id);
    const r = await call('POST', '/system/reviews', { token: rev.access, json: { resource: 8, object: q2.id, version: qv.version ?? (await call('GET', `/system/questions/${q2.id}/versions`, { token: A })).body.items[0].version, verdict: 1, comment: 'Part (b) needs axes' } });
    check(r.status === 201 || r.status === 200, 'reviewer requests changes', r);
    const again = await call('POST', `/system/questions/${q2.id}/submit`, { token: A, json: {} });
    check(again.status === 409 && again.body.error === 'sent_back', 'API refuses resubmitting a sent-back version', again);
    await go(p, '/');
    await go(p, path + `?tab=questions&q=${q2.id}`);
    await p.waitForTimeout(1500);
    t = await snap(p);
    check(/Reviewers sent this version back/.test(t) && !/button "Submit for review"/.test(t), `sent-back note, no Submit @${w}`, t.split('\n').filter((l) => !/Submit"$|textbox/.test(l)).join('\n').slice(0, 1500));
    await p.screenshot({ path: `/tmp/look/content-sentback-${w}.png` });
  }
  await ctx.close();
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
