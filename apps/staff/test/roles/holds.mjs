// Holds (Geek, Dec 26): a reviewer who opens a queue item keeps one of its three places for 24 hours (Leave
// frees it); a sent-back item is fixed by one person at a time: Write takes the fix hold, others see who is
// fixing it and can't start, and those with reviews.release holds can free someone else's.
//   Same setup as matrix.mjs (services at 7353da2d or later); run: node test/roles/holds.mjs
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
const L = (s) => new RegExp(`^${s}( ${s})?$`);
const CONTENT = { title: 'Holds', objectives: ['hold'], blocks: [{ type: 'text', text: 'Find a common denominator.' }] };
async function lessonInReview(name, author) {
  const l = (await call('POST', `/system/topics/${topic.id}/lessons`, { token: A, json: { name } })).body;
  await call('POST', `/system/lessons/${l.id}/versions`, { token: author.access, json: { content: CONTENT } });
  await call('POST', `/system/lessons/${l.id}/submit`, { token: author.access, json: {} });
  return l;
}
const author = await staff('Ann Author', '000000000000000000000003', maths.id);
const fixer = await staff('Amina Fixer', '000000000000000000000003', maths.id);
const revs = [];
for (const i of [1, 2, 3, 4]) revs.push(await staff('Rita Reviewer ' + i, '000000000000000000000004', maths.id));
const holdsOf = async (id) => (await call('GET', `/system/holds?resource=7&object=${id}`, { token: A })).body;

for (const vp of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
  const w = vp.width;
  // ---- review places ----
  const l1 = await lessonInReview('Review place ' + w, author);
  {
    const { p, ctx, bad } = await as(revs[0], vp);
    await go(p, '/reviews');
    let t = await snap(p);
    check(/3 places left/.test(t), `queue shows 3 places left @${w}`, t.slice(0, 600));
    await go(p, `/reviews/lessons/${l1.id}`);
    await p.waitForTimeout(1500);
    t = await snap(p);
    check(/Your place is kept until/.test(t), `opening takes a place @${w}`, t.slice(0, 900));
    let h = await holdsOf(l1.id);
    check(h.review?.some((x) => x.staff === revs[0].id), `API lists the reviewer's place @${w}`, h);
    await go(p, '/reviews'); t = await snap(p);
    check(/Yours/.test(t), `queue marks the item as yours @${w}`, t.slice(0, 600));
    await go(p, `/reviews/lessons/${l1.id}`); await p.waitForTimeout(1500);
    await p.getByRole('button', { name: /Leave/ }).first().click(); await p.waitForTimeout(1500);
    h = await holdsOf(l1.id);
    check(!h.review?.some((x) => x.staff === revs[0].id), `Leave frees the place @${w}`, h);
    check(bad.length === 0, `no failed requests (reviewer) @${w}`, bad);
    await ctx.close();
  }
  // Two others hold places; a third reviewer still gets one and sees 1 left before.
  for (const r of [revs[1], revs[2]]) await call('POST', '/system/holds', { token: r.access, json: { resource: 7, object: l1.id, kind: 0 } });
  {
    const { p, ctx } = await as(revs[3], vp);
    await go(p, '/reviews');
    const t = await snap(p);
    check(/1 place left/.test(t), `queue shows 1 place left @${w}`, t.slice(0, 600));
    await go(p, `/reviews/lessons/${l1.id}`); await p.waitForTimeout(1500);
    check(/Your place is kept until/.test(await snap(p)), `the last place is taken @${w}`);
    await ctx.close();
  }
  {
    const { p, ctx } = await as(revs[0], vp);
    await go(p, '/reviews');
    const t = await snap(p);
    check(!t.includes('Review place ' + w), `a full item leaves the queue @${w}`, t.slice(0, 600));
    await ctx.close();
  }

  // ---- fixing a sent-back lesson ----
  const l2 = await lessonInReview('Fix me ' + w, author);
  const ver = (await call('GET', `/system/lessons/${l2.id}/versions`, { token: A })).body.items[0].version;
  await call('POST', '/system/holds', { token: revs[0].access, json: { resource: 7, object: l2.id, kind: 0 } });
  const rv = await call('POST', '/system/reviews', { token: revs[0].access, json: { resource: 7, object: l2.id, version: ver, verdict: 1, comment: 'Needs an example' } });
  check(rv.status === 201 || rv.status === 200, `sent back @${w}`, rv);
  const path = `/curriculum/${cur.id}/${g7.id}/${maths.id}/${topic.id}/${l2.id}`;
  {
    const { p, ctx, bad } = await as(author, vp);
    await go(p, path);
    await tap(p, L('Write'));
    let t = await snap(p);
    check(/textbox/.test(t) && /Cancel/.test(t), `Write opens the editor and takes the fix @${w}`, t.slice(0, 600));
    let h = await holdsOf(l2.id);
    check(h.fix?.[0]?.staff === author.id, `API: the author holds the fix @${w}`, h);
    await tap(p, 'Cancel');
    await p.getByRole('button', { name: /^(Discard|Leave)/ }).first().click({ timeout: 1500 }).catch(() => {});
    await p.waitForTimeout(1200);
    h = await holdsOf(l2.id);
    check(!h.fix?.length, `leaving the editor without saving frees the fix @${w}`, h);
    // Someone else (their AI) is fixing it: the author is told and the editor does not open.
    const hf = await call('POST', '/system/holds', { token: fixer.access, json: { resource: 7, object: l2.id, kind: 1, source: 'ai' } });
    check(hf.status === 201, `another author's AI takes the fix @${w}`, hf);
    await go(p, '/'); await go(p, path);
    t = await snap(p);
    check(/Amina Fixer \(AI\) is fixing it/.test(t), `the note says who is fixing @${w}`, t.slice(0, 900));
    await tap(p, L('Write'));
    t = await snap(p);
    check(!/button "Cancel"/.test(t), `Write does not open while someone else fixes @${w}`, t.slice(0, 600));
    check(!t.includes('Release'), `no Release without reviews.release holds @${w}`);
    check(bad.filter((b) => !/409 POST \/system\/holds/.test(b)).length === 0, `no failed requests (author) @${w}`, bad);
    await ctx.close();
  }
  {
    // The admin may release someone else's hold.
    const { p, ctx } = await as(admin, vp);
    await go(p, path);
    await p.getByRole('button', { name: /Release/ }).first().click(); await p.waitForTimeout(1500);
    const h = await holdsOf(l2.id);
    check(!h.fix?.length, `admin releases the fixer's hold @${w}`, h);
    check(/Save a new version with the changes/.test(await snap(p)), `note no longer names a fixer @${w}`);
    await ctx.close();
  }
}
await browser.close();
console.log(`${passed} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);
