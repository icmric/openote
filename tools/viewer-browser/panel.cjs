// Signs in to /manage in a real browser against the local server (tools/viewer-browser/run.sh, docs/server/31): by the
// app's link, by a code and by a passkey (Chromium's stand-in for a fingerprint reader), which then confirms a big change. Exits 1 on any failure. SHOTS (optional): a folder for a picture of every page.
const { chromium } = require('playwright');
const fs = require('fs');
const [origin, file] = process.argv.slice(2);
const { panel } = JSON.parse(fs.readFileSync(file, 'utf8'));
let bad = 0;
const check = (ok, what) => { console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`); if (!ok) bad = 1; };
const shots = process.env.SHOTS;

async function open(browser, url, opts = {}) {
  const page = await (await browser.newContext({ viewport: { width: 1180, height: 760 }, deviceScaleFactor: 2, ...opts })).newPage();
  const seen = { calls: [], refused: [], errors: [], outside: [] };
  page.on('pageerror', (e) => seen.errors.push(String(e)));
  page.on('request', (r) => { if (!/^(blob|data):/.test(r.url()) && !r.url().startsWith(origin)) seen.outside.push(r.url()); });
  page.on('response', (r) => {
    const u = new URL(r.url());
    if (!u.pathname.startsWith('/api/')) return;
    seen.calls.push(`${r.status()} ${r.request().method()} ${u.pathname}`);
    if (r.status() >= 400) seen.refused.push(`${r.status()} ${r.request().method()} ${u.pathname}`);
  });
  page.setDefaultTimeout(8000);
  await page.goto(url);
  // The app draws on a canvas: what a screen reader is given is what a test can read and press.
  await page.locator('flt-semantics-placeholder').waitFor({ state: 'attached', timeout: 30000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  return { page, seen };
}
const words = (page) => page.evaluate(() => [...document.querySelectorAll('flt-semantics-host *')].map((e) => e.getAttribute('aria-label') || (e.children.length ? '' : e.textContent)).filter(Boolean).join('\n'));
async function until(page, text, ms = 15000) {
  for (const end = Date.now() + ms; Date.now() < end; await page.waitForTimeout(100)) if ((await words(page)).includes(text)) return true;
  return false;
}
const shot = async (page, name) => { if (shots) await page.screenshot({ path: `${shots}/${name}.png` }); };

(async () => {
  const b = await chromium.launch({ args: ['--no-sandbox'] });
  const { page, seen } = await open(b, panel.link);
  const inside = await until(page, 'Sign out');
  check(inside, 'the link from the app signs in');
  if (!inside) {
    await shot(page, 'not-in');
    console.log(await words(page), seen.errors, seen.calls, page.url());
    process.exit(1);
  }
  check(page.url() === `${origin}/manage`, 'the secret leaves the address bar');
  for (const name of ['Overview', 'People', 'Server', 'Notebooks', 'Account']) {
    await page.getByRole('button', { name, exact: true }).first().click();
    await page.waitForTimeout(1500);
    await shot(page, name.toLowerCase());
    if (process.env.WORDS) console.log(`--- ${name}\n${await words(page)}`);
  }
  check(seen.errors.length === 0, `no page breaks ${seen.errors.join(' | ')}`);
  check(seen.outside.length === 0, `nothing is asked of any other address ${seen.outside.join(' ')}`);
  check(!seen.calls.some((c) => c.includes('/api/v1/n/')), 'no notebook is asked for');
  // Parts only the app has, and a test server that cannot reach GitHub.
  const expected = ['403 GET /api/v1/org/offsite', '403 GET /api/v1/org/rollback', '503 POST /api/v1/org/updates/check'];
  check(seen.refused.every((r) => expected.includes(r)), `nothing else is refused: ${seen.refused.join(', ')}`);
  await page.getByRole('button', { name: 'Sign out', exact: true }).first().click();
  check(await until(page, 'signed out'), 'Sign out goes back to the sign-in');
  await shot(page, 'signed-out');

  const again = await open(b, panel.link);
  check(await until(again.page, 'already used'), 'the link works once');
  await shot(again.page, 'link-used');

  const typed = await open(b, `${origin}/manage`, { colorScheme: 'dark' });
  check(await until(typed.page, 'Manage this server'), 'without a link it asks for a code');
  const box = typed.page.getByLabel('Code from Add device');
  await box.click();
  await typed.page.keyboard.type(panel.code, { delay: 20 });
  await shot(typed.page, 'code-dark');
  await typed.page.keyboard.press('Enter');
  check(await until(typed.page, 'Sign out'), 'the code from Add device signs in');
  await typed.page.waitForTimeout(1500);
  await shot(typed.page, 'overview-dark');

  const p = typed.page;
  const press = (name) => p.getByRole('button', { name, exact: true }).first().click();
  const cdp = await p.context().newCDPSession(p);
  await cdp.send('WebAuthn.enable');
  const { authenticatorId } = await cdp.send('WebAuthn.addVirtualAuthenticator', { options: { protocol: 'ctap2', transport: 'internal', hasResidentKey: true, hasUserVerification: true, isUserVerified: true } });
  const calls = (c) => typed.seen.calls.filter((x) => x === c).length;
  const change = 'PATCH /api/v1/org/updates';
  const flip = async () => {
    await press('Server');
    await p.waitForTimeout(1000);
    await p.getByRole('switch').first().click();
    await p.waitForTimeout(500);
    if ((await words(p)).includes('Turn off')) await press('Turn off');
    await p.waitForTimeout(1500);
  };
  await flip();
  check(calls(`403 ${change}`) === 1 && (await until(p, 'Big changes need a passkey')), 'a big change is refused without a passkey, and it offers to add one');
  await shot(p, 'passkey-offer');
  await press('Cancel');
  check(await until(p, 'Add a passkey in Account'), 'cancelled, it says what to do');
  await shot(p, 'passkey-needed');
  await press('Account');
  await press('Add passkey');
  check(await until(p, 'Remove'), 'a passkey is added');
  await p.waitForTimeout(300);
  await shot(p, 'passkey-added');
  await flip();
  check(calls(`200 ${change}`) === 1, 'the passkey lets the change through');
  await cdp.send('WebAuthn.setUserVerified', { authenticatorId, isUserVerified: false });
  await flip();
  check(calls(`200 ${change}`) === 1 && (await until(p, 'Nothing changed')), 'without the fingerprint nothing changes');
  await shot(p, 'passkey-cancelled');
  await cdp.send('WebAuthn.setUserVerified', { authenticatorId, isUserVerified: true });
  await press('Sign out');
  check(await until(p, 'Use a passkey'), 'signed out, it offers the passkey');
  await press('Use a passkey');
  check(await until(p, 'Sign out'), 'the passkey signs in');
  check(typed.seen.errors.length === 0, `no page breaks with passkeys ${typed.seen.errors.join(' | ')}`);
  await b.close();
  process.exit(bad);
})();
