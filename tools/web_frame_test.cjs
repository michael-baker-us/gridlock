// Optional local benchmark. Playwright belongs to the test runner only.
// Serve a Web export, then run node tools/web_frame_test.cjs <url> [desktop|phone] [seconds] [rain].
const { chromium, webkit } = require('playwright');
const [url = 'http://127.0.0.1:8192/', device = 'desktop', duration = '20', weather = 'clear'] = process.argv.slice(2);
const phone = device === 'phone';
const seconds = Number(duration);
if (!['localhost', '127.0.0.1', '[::1]'].includes(new URL(url).hostname)
    || !['desktop', 'phone'].includes(device) || !Number.isInteger(seconds)
    || seconds < 1 || seconds > 3600 || !['clear', 'rain'].includes(weather)) {
  throw new Error('Use a local Web export, desktop or phone, 1–3600 seconds, and clear or rain.');
}

async function measure() {
  const browser = phone ? await webkit.launch() : await chromium.launch({channel: 'chrome', headless: false});
  try {
    const viewport = phone ? {width: 390, height: 844} : {width: 1512, height: 982};
    const page = await browser.newPage({viewport, deviceScaleFactor: phone ? 3 : 2, hasTouch: phone, isMobile: phone});
    // Count first-use shader compilation separately from startup. This only
    // runs on compilation, leaving the browser's frame loop untouched.
    let gameplayShaders = 0;
    await page.addInitScript(() => {
      const gl = WebGL2RenderingContext.prototype;
      const compile = gl.compileShader;
      gl.compileShader = function (shader) {
        if (!document.getElementById('status')) console.debug('Gridlock gameplay shader');
        return compile.call(this, shader);
      };
    });
    // Set the existing isolated stress flags in this page only.
    const args = ['--', '--seed=1725', '--level=22', '--continuous-flow',
      '--stress-seconds=' + seconds, '--weather=' + weather,
      '--time-of-day=' + (weather === 'rain' ? 'night' : 'day')];
    await page.route('**/game.html', async route => {
      const response = await route.fetch();
      const html = await response.text();
      const body = html.replace(/"args":\s*\[\]/, '"args":' + JSON.stringify(args));
      if (body === html) throw new Error('Could not locate empty Godot launch arguments');
      await route.fulfill({response, body});
    });
    const report = new Promise((resolve, reject) => {
      let output = '';
      let started = false;
      page.on('pageerror', reject);
      page.on('crash', () => reject(new Error('Browser page crashed')));
      page.on('console', message => {
        const text = message.text();
        if (text === 'Gridlock gameplay shader') gameplayShaders++;
        if (message.type() === 'error') reject(new Error(text));
        if (text.includes('Stress report:')) started = true;
        if (!started) return;
        output += text + '\n';
        if (output.includes('{') && output.includes('}')) {
          try { resolve(JSON.parse(output.slice(output.indexOf('{'), output.lastIndexOf('}') + 1))); }
          catch (error) { reject(error); }
        }
      });
    });
    const timer = setTimeout(() => page.close().catch(() => {}), (seconds + 90) * 1000);
    try {
      const closed = page.waitForEvent('close', {timeout: 0}).then(() => { throw new Error('No stress report'); });
      const [, stats] = await Promise.all([page.goto(url), Promise.race([report, closed])]);
      if (!stats.completed || !stats.crossing_releases || stats.platform !== 'Web') throw new Error('Incomplete web drive');
      console.log(JSON.stringify({device, browser: browser.version(), css_viewport: viewport, pixel_ratio: phone ? 3 : 2, weather,
        gameplay_shaders: gameplayShaders, average_fps: stats.frames / stats.duration_seconds, ...stats}, null, 2));
    } finally {
      clearTimeout(timer);
    }
  } finally {
    await browser.close();
  }
}
measure().catch(error => { console.error(error); process.exitCode = 1; });
