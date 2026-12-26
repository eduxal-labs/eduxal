// Write flows through the Console UI (web build) by narrow roles, each checked on the API afterwards:
//  - a scoped reviewer approves a lesson from Reviews;
//  - Support suspends a user from Users;
//  - a curriculum head (by relationship) adds a grade from the curriculum's + button;
//  - a department head edits a member's job title;
//  - a reviewer's page offers no edit of the lesson (refusal by hiding).
//   Same setup as matrix.mjs; run: node test/roles/flows.mjs
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const BASE = process.env.BASE ?? 'http://localhost:8787';
const APP = process.env.APP ?? 'http://localhost:8080';
const ADMIN = process.env.ADMIN ?? '+254700000001';
let fails = 0, passed = 0;
const check = (ok, what, extra) => { if (ok) passed++; else { fails++; console.error('FAIL', what, extra === undefined ? '' : JSON.stringify(extra).slice(0, 500)); } };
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
  const v = await call('POST', '/auth/verify', { json: { phone: p, code: login.body.code, device: { name: 'Flows', platform: 2 } } });
  if (v.body.next === 'signed_in') return v.body;
  return (await call('POST', '/auth/setup', { token: v.body.setup, json: { name, terms: true, device: { name: 'Flows', platform: 2 } } })).body;
}
const A = (await signIn(ADMIN, 'Admin Person')).access;
async function staff(name, { role, scope = 5, object, head, dept } = {}) {
  const ph = phone();
  const h = await call('POST', '/system/staff', { token: A, json: { phone: ph, name, title: name, department: dept } });
  if (role) await call('POST', '/system/relations', { token: A, json: { role, scope, object, kind: 0, holder: h.body.id } });
  if (head) await call('PUT', `/system/curriculums/${head}/members/${h.body.id}`, { token: A, json: { relationship: 1 } });
  return { ...(await signIn(ph, name)), id: h.body.id };
}

// Seed: a lesson in review under Grade 7 Mathematics.
const stamp = Date.now();
const cur = (await call('POST', '/system/curriculums', { token: A, json: { name: 'Flows ' + stamp } })).body;
const g7 = (await call('POST', `/system/curriculums/${cur.id}/grades`, { token: A, json: { name: 'Grade 7' } })).body;
const maths = (await call('POST', `/system/grades/${g7.id}/subjects`, { token: A, json: { name: 'Mathematics' } })).body;
const topic = (await call('POST', `/system/subjects/${maths.id}/topics`, { token: A, json: { name: 'Fractions' } })).body;
const lesson = (await call('POST', `/system/topics/${topic.id}/lessons`, { token: A, json: { name: 'Adding fractions ' + stamp, minutes: 40 } })).body;
const author = await staff('Flow Author', { role: '000000000000000000000003', scope: 2, object: maths.id });
const v1 = (await call('POST', `/system/lessons/${lesson.id}/versions`, { token: author.access, json: { content: { title: 'Adding fractions', objectives: ['add fractions'], blocks: [{ type: 'text', text: 'Find a common denominator.' }] } } })).body;
await call('POST', `/system/lessons/${lesson.id}/submit`, { token: author.access, json: {} });

const browser = await chromium.launch();
async function as(tok, vp = { width: 390, height: 844 }) {
  const ctx = await browser.newContext({ viewport: vp });
  await ctx.addInitScript((t) => {
    if (!sessionStorage.getItem('seeded')) {
      localStorage.setItem('flutter.eduxal.staff.tokens', JSON.stringify(JSON.stringify({ access: t.access, refresh: t.refresh, expires: t.expires })));
      sessionStorage.setItem('seeded', '1');
    }
  }, tok);
  const p = await ctx.newPage();
  const bad = [];
  p.on('response', (r) => { if (r.url().startsWith(BASE) && (r.status() === 403 || r.status() >= 500)) bad.push(`${r.status()} ${r.request().method()} ${r.url().slice(BASE.length)}`); });
  await p.goto(`${APP}/`); await p.waitForTimeout(3500);
  await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  return { p, ctx, bad };
}
const go = async (p, path) => { await p.evaluate((h) => { location.hash = h; }, '#' + path); await p.waitForTimeout(2500); };
const snap = (p) => p.locator('body').ariaSnapshot();
const button = (p, name) => p.getByRole('button', { name }).first();
const tap = async (p, name) => { await button(p, name).click({ timeout: 8000 }); await p.waitForTimeout(1500); };
async function flow(name, fn) {
  try { await fn(); } catch (e) { fails++; console.error('FAIL', name, String(e.message).split('\n').slice(0, 3).join(' | ')); try { await (globalThis.lastPage)?.screenshot({ path: '/tmp/look/flow-' + name.replace(/\W/g, '') + '.png' }); } catch {} }
}

for (const vp of [{ width: 390, height: 844 }, { width: 1400, height: 900 }]) {
  const w = vp.width;

  // 1. A reviewer scoped to Grade 7 Mathematics approves the lesson from Reviews.
  await flow(`reviewer approves @${w}`, async () => {
    const rev = await staff('Flow Reviewer ' + w, { role: '000000000000000000000004', scope: 2, object: maths.id });
    const { p, ctx, bad } = await as(rev, vp); globalThis.lastPage = p;
    await go(p, '/reviews');
    await tap(p, new RegExp('Adding fractions ' + stamp));
    check(!/button "Edit lesson/.test(await snap(p)), `reviewer sees no lesson edit @${w}`);
    await tap(p, /^Approve$/);
    await p.waitForTimeout(1500);
    const mine = (await call('GET', `/system/lessons/${lesson.id}/versions/${v1.version}`, { token: A })).body.reviews ?? [];
    check(mine.some((r) => r.staff === rev.id && r.verdict === 0), `approval stored @${w}`, mine);
    check(bad.length === 0, `no refusals for the reviewer @${w}`, bad);
    await ctx.close();
  });

  // 2. Support suspends a user from Users, then lifts nothing it may not.
  await flow(`support suspends @${w}`, async () => {
    const sup = await staff('Flow Support ' + w, { role: '000000000000000000000008' });
    const victim = await signIn(phone(), 'Flow Victim ' + w);
    const { p, ctx, bad } = await as(sup, vp); globalThis.lastPage = p;
    await go(p, `/users/${victim.user}`);
    const t = await snap(p);
    const can = (await call('GET', '/system/me', { token: sup.access })).body.can;
    const may = (can.suspensions?.suspend ?? []).length > 0;
    check(/Suspend/.test(t) === may, `Suspend shown iff suspensions.suspend @${w}`, { may });
    if (may) {
      // On phones extra actions sit in the ⋯ menu.
      if (!(await button(p, /^Suspend( Suspend)?$/).isVisible().catch(() => false))) {
        await tap(p, /More actions/);
        await p.getByText('Suspend', { exact: true }).last().click({ timeout: 5000 });
      } else await tap(p, /^Suspend( Suspend)?$/);
      await p.waitForTimeout(1200);
      if (process.env.DUMP) console.log(await snap(p));
      await p.getByRole('textbox').first().fill('Spam reports');
      await button(p, /^Suspend$/).last().click({ timeout: 8000 });
      await p.waitForTimeout(1500);
      const s = (await call('GET', `/system/users/${victim.user}`, { token: A })).body;
      check((s.suspensions ?? []).length > 0, `suspension stored @${w}`, s.suspensions);
    }
    check(bad.length === 0, `no refusals for Support @${w}`, bad);
    await ctx.close();
  });

  // 3. A curriculum head (relationship, no role) adds a grade.
  await flow(`head adds a grade @${w}`, async () => {
    const head = await staff('Flow Head ' + w, { head: cur.id });
    const { p, ctx, bad } = await as(head, vp); globalThis.lastPage = p;
    await go(p, `/curriculum/${cur.id}`);
    // One + per tab: on the Grades tab it is "Add a grade" itself.
    await tap(p, /^Add( Add)?$/);
    await p.getByRole('textbox').first().fill('Grade 9 ' + w);
    await p.getByRole("button", { name: /^Add( Add)?$/ }).last().click({ timeout: 8000 }); await p.waitForTimeout(900);
    const grades = (await call('GET', `/system/curriculums/${cur.id}/grades`, { token: A })).body.items.map((g) => g.name);
    check(grades.includes('Grade 9 ' + w), `grade added @${w}`, grades);
    check(new RegExp('Grade 9 ' + w).test(await snap(p)), `new grade listed @${w}`);
    check(bad.length === 0, `no refusals for the head @${w}`, bad);
    await ctx.close();
  });

  // 4. A department head edits the job title of someone in their department.
  await flow(`department head edits a title @${w}`, async () => {
    const dept = (await call('POST', '/system/departments', { token: A, json: { name: 'Flow team ' + stamp + w } })).body;
    const boss = await staff('Flow Boss ' + w, { dept: dept.id });
    await call('PUT', `/system/departments/${dept.id}/members/${boss.id}`, { token: A, json: { head: true } });
    const member = await staff('Flow Member ' + w, { dept: dept.id });
    const { p, ctx, bad } = await as(boss, vp); globalThis.lastPage = p;
    await go(p, `/staff/${member.id}`);
    await tap(p, /^Title( Title)?$/);
    await p.getByRole('textbox').first().fill('Senior agent');
    await tap(p, /^Update$/);
    const s = (await call('GET', `/system/staff/${member.id}`, { token: A })).body;
    check(s.title === 'Senior agent', `title stored @${w}`, s.title);
    check(bad.length === 0, `no refusals for the department head @${w}`, bad);
    await ctx.close();
  });
}
await browser.close();
console.log(fails ? `${fails} failed, ${passed} passed` : `ok: ${passed} checks passed`);
process.exit(fails ? 1 : 0);
