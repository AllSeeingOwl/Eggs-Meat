// Browser smoke test for the web export.
//
// Serves build/web with the headers Godot 4.2's threaded web build needs
// (cross-origin isolation), opens it in headless Chromium with software WebGL,
// and checks that:
//   1. the game boots to the title screen ("EVM: <level> ready" in the console)
//   2. Enter starts a round ("EVM: <level> round started")
//   3. the frame isn't blank, and nothing logged a script/shader error.
//   4. on an emulated phone, the "play on a computer" screen shows instead,
//      the game doesn't download, and "Try it here anyway" starts it.
//   5. the pitch page (about.html) loads with all its images, video and fonts,
//      and the game page links to it.
// It saves a screenshot either way, so a failing run shows what went wrong.
//
//   node ci/web_smoke.js [build_dir] [out_dir]

const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium, devices } = require('playwright');

const BUILD = path.resolve(process.argv[2] || 'build/web');
const OUT = path.resolve(process.argv[3] || 'smoke-out');
const BOOT_TIMEOUT = 120000; // Software WebGL on a CI runner is slow to compile shaders.

const TYPES = {
  '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.mp4': 'video/mp4',
  '.ttf': 'font/ttf',
};

// Godot prints errors through console.error; these are the ones that matter.
const FATAL = [/SCRIPT ERROR/, /Parse Error/, /shader/i, /Failed to load/, /WebGL/i, /ERROR:/];
// Browser noise that isn't the game's fault.
const IGNORE = [/AudioContext/i, /favicon/i, /autoplay/i, /GPU stall/i, /GL_CLOSE_PATH_NV/i];

function serve(dir) {
  const server = http.createServer((req, res) => {
    const file = path.join(dir, decodeURIComponent(req.url.split('?')[0]).replace(/^\/$/, '/index.html'));
    if (!file.startsWith(dir) || !fs.existsSync(file)) {
      res.writeHead(404);
      res.end();
      return;
    }
    res.writeHead(200, {
      'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream',
      'Cross-Origin-Opener-Policy': 'same-origin',
      'Cross-Origin-Embedder-Policy': 'require-corp',
    });
    fs.createReadStream(file).pipe(res);
  });
  return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server)));
}

function waitForLog(logs, pattern, timeout) {
  return new Promise((resolve, reject) => {
    const start = Date.now();
    const tick = () => {
      const hit = logs.find((l) => pattern.test(l.text));
      if (hit) return resolve(hit);
      if (Date.now() - start > timeout) return reject(new Error(`timed out waiting for ${pattern}`));
      setTimeout(tick, 250);
    };
    tick();
  });
}

// Spread of pixel values in the screenshot: a blank or single-colour frame is ~0.
async function frameVariety(browser, png) {
  const page = await browser.newPage();
  const result = await page.evaluate(async (b64) => {
    const img = new Image();
    img.src = 'data:image/png;base64,' + b64;
    await img.decode();
    const c = document.createElement('canvas');
    c.width = img.width;
    c.height = img.height;
    const ctx = c.getContext('2d');
    ctx.drawImage(img, 0, 0);
    const d = ctx.getImageData(0, 0, c.width, c.height).data;
    const colours = new Set();
    let sum = 0, sumSq = 0, n = 0;
    for (let i = 0; i < d.length; i += 4 * 37) { // Sample every 37th pixel.
      const v = (d[i] + d[i + 1] + d[i + 2]) / 3;
      sum += v; sumSq += v * v; n++;
      colours.add((d[i] >> 4) << 8 | (d[i + 1] >> 4) << 4 | (d[i + 2] >> 4));
    }
    const mean = sum / n;
    return { stddev: Math.sqrt(sumSq / n - mean * mean), colours: colours.size };
  }, png.toString('base64'));
  await page.close();
  return result;
}

(async () => {
  if (!fs.existsSync(path.join(BUILD, 'index.html'))) {
    console.error(`No web build at ${BUILD}`);
    process.exit(2);
  }
  fs.mkdirSync(OUT, { recursive: true });
  const server = await serve(BUILD);
  const url = `http://127.0.0.1:${server.address().port}/index.html`;
  const browser = await chromium.launch({
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const logs = [];
  page.on('console', (m) => logs.push({ type: m.type(), text: m.text() }));
  page.on('pageerror', (e) => logs.push({ type: 'pageerror', text: String(e) }));

  const failures = [];
  try {
    await page.goto(url);
    const ready = await waitForLog(logs, /EVM: \w+ ready/, BOOT_TIMEOUT);
    const level = ready.text.match(/EVM: (\w+) ready/)[1];
    console.log(`booted: ${ready.text}`);
    await page.waitForTimeout(1500);
    await page.screenshot({ path: path.join(OUT, 'title.png') });

    await page.mouse.click(640, 360); // Give the canvas keyboard focus.
    await page.keyboard.press('Enter');
    const started = await waitForLog(logs, new RegExp(`EVM: ${level} round started`), 30000);
    console.log(`started: ${started.text}`);
    await page.waitForTimeout(6000); // Let bots and the Meathead move about.
    const png = await page.screenshot({ path: path.join(OUT, 'round.png') });

    const v = await frameVariety(browser, png);
    console.log(`frame: stddev ${v.stddev.toFixed(1)}, ${v.colours} colours`);
    if (v.stddev < 8 || v.colours < 40) failures.push(`frame looks blank (stddev ${v.stddev.toFixed(1)}, ${v.colours} colours)`);
  } catch (e) {
    failures.push(e.message);
    await page.screenshot({ path: path.join(OUT, 'failure.png') }).catch(() => {});
  }

  // Phone: the page should show the "play on a computer" screen, and only
  // fetch the game (index.wasm) once the visitor asks to try it anyway.
  const phone = await browser.newContext({ ...devices['Pixel 7'] });
  const ppage = await phone.newPage();
  ppage.on('console', (m) => logs.push({ type: m.type(), text: `[phone] ${m.text()}` }));
  ppage.on('pageerror', (e) => logs.push({ type: 'pageerror', text: `[phone] ${e}` }));
  const fetched = [];
  ppage.on('request', (r) => fetched.push(r.url()));
  try {
    await ppage.goto(url);
    await ppage.waitForSelector('#phone-gate.show', { timeout: 10000 });
    await ppage.waitForTimeout(2000); // Let the video show a frame.
    await ppage.screenshot({ path: path.join(OUT, 'phone.png') });
    console.log('phone: "play on a computer" screen shown');
    if (fetched.some((u) => u.endsWith('.wasm'))) failures.push('phone: the game downloaded behind the phone screen');
    if (!fetched.some((u) => u.endsWith('trailer.mp4'))) failures.push('phone: the page did not load trailer.mp4');
    await ppage.tap('#phone-gate-anyway');
    await ppage.waitForSelector('#phone-gate', { state: 'hidden', timeout: 5000 });
    await ppage.waitForFunction(() => performance.getEntriesByType('resource').some((e) => e.name.endsWith('.wasm')), null, { timeout: 15000 });
    console.log('phone: "Try it here anyway" starts the game');
  } catch (e) {
    failures.push(`phone: ${e.message}`);
    await ppage.screenshot({ path: path.join(OUT, 'phone-failure.png') }).catch(() => {});
  }
  await phone.close();

  // The pitch page: every image, the video and both fonts must load.
  const about = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  about.on('console', (m) => logs.push({ type: m.type(), text: `[about] ${m.text()}` }));
  about.on('pageerror', (e) => logs.push({ type: 'pageerror', text: `[about] ${e}` }));
  const missing = [];
  about.on('response', (r) => { if (r.status() >= 400) missing.push(`${r.status()} ${r.url()}`); });
  try {
    const linked = await page.evaluate(() => !!document.querySelector('a[href="about.html"]'));
    if (!linked) failures.push('the game page has no link to about.html');
    await about.goto(url.replace('index.html', 'about.html'), { waitUntil: 'load' });
    await about.evaluate(() => Promise.all([...document.images].map((i) => i.decode().catch(() => {}))));
    await about.evaluate(() => document.fonts.ready);
    const report = await about.evaluate(() => ({
      images: document.images.length,
      broken: [...document.images].filter((i) => !i.naturalWidth).map((i) => i.getAttribute('src')),
      fonts: [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family),
      video: document.querySelector('video') && document.querySelector('video').readyState,
    }));
    await about.screenshot({ path: path.join(OUT, 'about.png'), fullPage: true });
    console.log(`about: ${report.images} images, fonts ${report.fonts.join(', ') || 'none'}, video readyState ${report.video}`);
    if (report.images < 5 || report.broken.length) failures.push(`about: broken images ${report.broken.join(', ')}`);
    if (!report.fonts.some((f) => f.includes('Cinzel')) || !report.fonts.some((f) => f.includes('Bangers'))) failures.push('about: the Cinzel and Bangers fonts did not load');
    if (missing.length) failures.push(`about: missing files ${missing.join(', ')}`);
  } catch (e) {
    failures.push(`about: ${e.message}`);
  }
  await about.close();

  for (const l of logs) {
    const bad = (l.type === 'error' || l.type === 'pageerror') && FATAL.some((p) => p.test(l.text))
      && !IGNORE.some((p) => p.test(l.text));
    if (bad) failures.push(`console ${l.type}: ${l.text}`);
  }
  fs.writeFileSync(path.join(OUT, 'console.log'), logs.map((l) => `[${l.type}] ${l.text}`).join('\n') + '\n');

  await browser.close();
  server.close();
  if (failures.length) {
    console.error('WEB SMOKE TEST FAILED:\n  ' + failures.join('\n  '));
    process.exit(1);
  }
  console.log('Web smoke test passed.');
})();
