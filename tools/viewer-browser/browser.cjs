// Opens the links in a real browser against the local server (tools/viewer-browser/run.sh). Exits 1 on any failure.
const { chromium } = require('playwright');
const fs = require('fs');
const [origin, file, phase] = process.argv.slice(2);
const seed = JSON.parse(fs.readFileSync(file, 'utf8'));
const short = seed.link.split('/j/')[1].split('#')[0];
const token = seed.link.split('#')[1];
let bad = 0;
const check = (ok, what) => { console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`); if (!ok) bad = 1; };

async function visit(browser, hash) {
  const ctx = await browser.newContext({ viewport: { width: 1000, height: 700 } });
  const page = await ctx.newPage();
  const seen = { lookup: null, join: null, joinBody: '', session: null, fragmentReferer: false, inputs: 0 };
  page.on('response', (r) => {
    const u = r.url();
    if (u.endsWith('/api/v1/join/lookup')) seen.lookup = r.status();
    if (u.endsWith('/api/v1/join')) { seen.join = r.status(); seen.joinBody = r.request().postData() || ''; }
    if (u.endsWith('/api/v1/session')) seen.session = r.status();
  });
  page.on('request', (r) => { if ((r.headers()['referer'] || '').includes('#')) seen.fragmentReferer = true; });
  await page.goto(`${origin}/web/#${hash}`);
  await page.waitForTimeout(12000);
  seen.inputs = await page.locator('input, textarea').count();
  seen.shot = await page.screenshot();
  await ctx.close();
  return seen;
}

(async () => {
  const b = await chromium.launch({ args: ['--no-sandbox'] });
  if (phase === 'before') {
    const link = await (await b.newContext()).newPage();
    const resp = await link.goto(seed.link, { waitUntil: 'domcontentloaded' });
    check(resp.headers()['referrer-policy'] === 'no-referrer', 'the link page sends no referrer');

    const code = short.replace(/\s/g, '');
    const good = await visit(b, `${code}.${token}`);
    fs.writeFileSync('viewer-opened.png', good.shot);
    check(good.join === 200 && good.session === 200, 'a view link joins and signs in');
    check(good.inputs === 0, 'it asks for no name');
    check(good.joinBody.includes('"token"') && !good.joinBody.includes('"code"'), 'it joins with the secret, not a typed code');
    check(!good.fragmentReferer, 'no request carries the secret in a Referer');

    const wrong = await visit(b, `${code}.${'A'.repeat(43)}`);
    check(wrong.lookup === 404 && wrong.join === null, 'a wrong secret is refused');

    const typed = await visit(b, code);
    check(typed.lookup === 200 && typed.join === null && typed.inputs > 0, 'the typed code alone still asks for a name');
  } else {
    const gone = await visit(b, `${short.replace(/\s/g, '')}.${token}`);
    check(gone.join === null, 'after Stop sharing the link no longer joins');
  }
  await b.close();
  process.exit(bad);
})();
