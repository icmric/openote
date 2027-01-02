// Manages a server in the browsers people have (docs/server/31): Chrome, Edge, Firefox and Safari, each through its own
// driver. Started by run.sh with BROWSER=chrome|edge|firefox|safari. Signs in by the app's link and by a code, looks at
// every page, and makes a big change: with a passkey where the browser has a stand-in for a fingerprint reader, and
// where it has none (Safari) up to the browser's own question. Exits 1 on any failure. PASSKEYS=yes fails when there is
// no stand-in, so a browser that had one is never quietly skipped;
// PASSKEYS=none is for an address where no browser has them, such as 127.0.0.1. SHOTS (optional): a folder for pictures.
const { Builder, By, Key } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const edge = require('selenium-webdriver/edge');
const firefox = require('selenium-webdriver/firefox');
const { VirtualAuthenticatorOptions, Protocol, Transport } = require('selenium-webdriver/lib/virtual_authenticator');
const fs = require('fs');

const [origin, file] = process.argv.slice(2);
const { panel } = JSON.parse(fs.readFileSync(file, 'utf8'));
const name = process.env.BROWSER;
const none = process.env.PASSKEYS === 'none';
const shots = process.env.SHOTS;
let bad = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  if (!ok) bad = 1;
  return ok;
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function builder() {
  const quiet = (o) => o.addArguments('--headless=new', '--no-sandbox', '--window-size=1180,860');
  const c = quiet(new chrome.Options());
  const e = quiet(new edge.Options());
  if (process.env.CHROME_BINARY) c.setChromeBinaryPath(process.env.CHROME_BINARY);
  const f = new firefox.Options().addArguments('-headless', '--width=1180', '--height=860');
  // Firefox only asks a driver's stand-in with these: else it waits for a USB key, or for Windows Hello.
  f.setPreference('security.webauth.webauthn_enable_softtoken', true);
  f.setPreference('security.webauth.webauthn_enable_usbtoken', false);
  if (process.env.FIREFOX_BINARY) f.setBinary(process.env.FIREFOX_BINARY);
  const b = new Builder().forBrowser({ edge: 'MicrosoftEdge' }[name] ?? name).setChromeOptions(c).setEdgeOptions(e).setFirefoxOptions(f);
  if (process.env.CHROMEDRIVER) b.setChromeService(new chrome.ServiceBuilder(process.env.CHROMEDRIVER));
  if (process.env.GECKODRIVER) b.setFirefoxService(new firefox.ServiceBuilder(process.env.GECKODRIVER));
  return b;
}

(async () => {
  const d = await builder().build();
  const caps = await d.getCapabilities();
  console.log(`--- ${caps.getBrowserName()} ${caps.getBrowserVersion()} on ${process.platform}`);
  const words = () =>
    d.executeScript(`return [...document.querySelectorAll('flt-semantics-host *')]
      .map((e) => e.getAttribute('aria-label') || (e.children.length ? '' : e.textContent)).filter(Boolean).join('\\n')`);
  const until = async (text, ms = 20000) => {
    for (const end = Date.now() + ms; Date.now() < end; await sleep(150)) if ((await words()).includes(text)) return true;
    return false;
  };
  const shot = async (n) => {
    if (shots) fs.writeFileSync(`${shots}/${name}-${process.platform}-${n}.png`, await d.takeScreenshot(), 'base64');
  };
  // The app draws on a canvas: what a screen reader is given is what a test can read and press.
  const open = async (url) => {
    await d.get('about:blank');
    await d.get(url);
    for (let i = 0; i < 300 && !(await d.executeScript(`return !!document.querySelector('flt-semantics-placeholder')`)); i++) await sleep(150);
    await d.executeScript(`window.broke = []; addEventListener('error', (e) => broke.push(String(e.message)));
      addEventListener('unhandledrejection', (e) => broke.push(String(e.reason)));
      document.querySelector('flt-semantics-placeholder').click()`);
  };
  const find = async (label, role = 'button') => {
    for (let i = 0; i < 60; i++, await sleep(150))
      for (const e of await d.findElements(By.css(`flt-semantics-host [role="${role}"]`)))
        try {
          if (label === null || ((await e.getAttribute('aria-label')) || (await e.getText())).trim() === label) return e;
        } catch {
          /* it was drawn again while this looked */
        }
    throw new Error(`no ${role} ${label}\n${await words()}`);
  };
  const press = async (label, role) => {
    for (let i = 0; ; i++)
      try {
        return await (await find(label, role)).click();
      } catch (e) {
        if (i === 3) throw e;
        await sleep(300);
      }
  };
  /** Whether the stand-in answers a request with nothing of Openote's in it: a button of its own and a real press. */
  const answers = async () => {
    await d.executeScript(`const b = document.body.appendChild(document.createElement('button'));
      b.id = 'probe'; b.style.cssText = 'position:fixed;left:0;top:0;width:80px;height:80px;z-index:99999';
      b.onclick = () => {
        const stop = new AbortController();
        setTimeout(() => stop.abort(), 8000);
        navigator.credentials.create({ signal: stop.signal, publicKey: {
          challenge: new Uint8Array(32), rp: { name: 'Probe' }, user: { id: new Uint8Array(16), name: 'probe', displayName: 'probe' },
          pubKeyCredParams: [{ type: 'public-key', alg: -7 }], authenticatorSelection: { residentKey: 'required', userVerification: 'required' },
        } }).then(() => (window.probed = 'made'), (e) => (window.probed = e.name + ': ' + e.message));
      }`);
    await (await d.findElement(By.id('probe'))).click();
    let said = null;
    for (let i = 0; i < 50 && !said; i++, await sleep(200)) said = await d.executeScript('return window.probed');
    await d.executeScript(`document.getElementById('probe').remove()`);
    return said ?? 'nothing';
  };
  const broke = () => d.executeScript('return window.broke');
  /** Turns automatic updates over, which is a big change. */
  const flip = async () => {
    await press('Server');
    await sleep(1000);
    await press(null, 'switch');
    await sleep(700);
    if ((await words()).includes('Turn off')) await press('Turn off');
    await sleep(1200);
  };
  /** What the switch on the page says now, or null while a dialog covers it. */
  const state = async () => {
    const v = await d.executeScript(`return document.querySelector('flt-semantics-host [role="switch"]')?.getAttribute('aria-checked') ?? null`);
    return v === null ? null : v === 'true';
  };
  /** Waits until [done]. A browser that lost track of the press asks for another, on a slow server well after the first. */
  const passkeyDone = async (done) => {
    for (const end = Date.now() + 20000; Date.now() < end; await sleep(150)) {
      if (await done()) return true;
      if ((await words()).includes('It confirms')) {
        console.log('     it asked for a fresh press');
        await press('Use a passkey');
        await sleep(1000);
      }
    }
    return false;
  };
  const isOn = async () => (await (await find(null, 'switch')).getAttribute('aria-checked')) === 'true';

  try {
    await open(panel.link);
    check(await until('Sign out', 60000), 'the link from the app signs in');
    check((await d.getCurrentUrl()) === `${origin}/manage`, 'the secret leaves the address bar');
    for (const page of ['Overview', 'People', 'Server', 'Notebooks', 'Account']) {
      await press(page);
      await sleep(700);
      await shot(page.toLowerCase());
    }
    check((await broke()).length === 0, `no page breaks ${await broke()}`);
    await press('Sign out');
    check(await until('signed out'), 'Sign out goes back to the sign-in');
    check((await words()).includes('Use a passkey') !== none, none ? 'no passkey is offered where none can work' : 'this browser is offered a passkey');

    await open(`${origin}/manage`);
    check(await until('Manage this server', 60000), 'without a link it asks for a code');
    await (await d.findElement(By.css('flt-semantics-host input'))).click();
    await sleep(300);
    // As a person types: a driver that sends it all at once is ahead of the page.
    for (const c of [...panel.code, Key.ENTER]) {
      await d.switchTo().activeElement().sendKeys(c);
      await sleep(40);
    }
    check(await until('Sign out'), 'the code from Add device signs in');

    let reader = false;
    if (!none)
    try {
      const o = new VirtualAuthenticatorOptions();
      o.setProtocol(Protocol.CTAP2);
      o.setTransport(Transport.INTERNAL);
      o.setHasResidentKey(true);
      o.setHasUserVerification(true);
      o.setIsUserVerified(true);
      await d.addVirtualAuthenticator(o);
      const said = process.env.PASSKEYS === 'maybe' ? await answers() : 'made';
      if (said !== 'made') throw new Error(`the driver takes one, but the browser's own request says ${said}`);
      // A new one, so the probe's own passkey is never the one that signs in.
      if (process.env.PASSKEYS === 'maybe') await d.removeVirtualAuthenticator().then(() => d.addVirtualAuthenticator(o));
      reader = true;
    } catch (e) {
      console.log(`     no stand-in for a fingerprint reader here: ${String(e.message).split('\n')[0]}`);
      if (process.env.PASSKEYS === 'yes') check(false, 'this browser has one');
    }

    // LATENCY=<ms>: every request takes this much longer (Chrome and Edge), to see that a slow server loses nothing.
    if (process.env.LATENCY) await d.setNetworkConditions({ offline: false, latency: +process.env.LATENCY, download_throughput: -1, upload_throughput: -1 });
    await press('Server');
    await sleep(1000 + 2 * (+process.env.LATENCY || 0));
    const was = await isOn();
    await flip();
    if (none) {
      check(await until('Do this in the Openote app'), 'a big change says to use the app');
      check((await isOn()) === was, 'and nothing changed');
      await press('Account');
      check(await until('Passkeys don’t work here'), 'Account says so too');
      await shot('none');
      await d.quit();
      process.exit(bad);
    }
    check(await until('Big changes need a passkey'), 'the first big change offers to add a passkey');
    await shot('offer');
    if (!reader) {
      await press('Cancel');
      check(await until('Add a passkey in Account'), 'cancelled, it says what to do');
      check((await isOn()) === was, 'and nothing changed');
    } else {
      await press('Add passkey');
      const changed = await passkeyDone(async () => ((await state()) ?? was) !== was);
      if (!check(changed, 'the passkey is added and the change goes through')) console.log(await words());
      await shot('changed');
      await press('Account');
      check(await until('Remove'), 'Account lists the passkey');
      await press('Sign out');
      await until('signed out');
      await press('Use a passkey');
      if (!check(await passkeyDone(async () => (await words()).includes('Overview')), 'the passkey signs in')) console.log(await words());
    }
    check((await broke()).length === 0, `nothing breaks ${await broke()}`);
  } catch (e) {
    check(false, String(e.stack ?? e));
    console.log(await words().catch(() => ''));
    await shot('failed').catch(() => {});
  }
  await d.quit();
  process.exit(bad);
})();
