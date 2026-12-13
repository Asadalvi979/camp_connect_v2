// Production-entry Chrome regression. Use a Phase 03 test manifest and synthetic fixtures.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const http = require('node:http');
const path = require('node:path');

async function main() {
  const [stack, buildDir, community = 'TEST private department'] = process.argv.slice(2);
  assert.match(stack ?? '', /^campconnect-p03-[0-9a-f]{16}$/);
  const project = path.resolve(__dirname, '..');
  const workspace = path.join(project, '.phase03', stack);
  assert.equal(await fs.realpath(workspace), workspace);
  const marker = JSON.parse(await fs.readFile(path.join(workspace, 'owner.json')));
  assert.equal(marker.name, stack);
  assert.equal(marker.purpose, 'disposable-synthetic');
  const config = JSON.parse(await fs.readFile(path.join(workspace, 'test.json')));
  const api = new URL(config.SUPABASE_URL);
  assert.equal(api.hostname, '127.0.0.1');
  assert.equal(api.protocol, 'http:');
  assert.ok(api.port);
  const root = await fs.realpath(path.resolve(buildDir));
  assert.ok(root.startsWith(path.join(project, 'build') + path.sep));
  await fs.access(path.join(root, 'main.dart.js'));
  const password = (await fs.readFile(path.join(workspace, 'fixture-password'), 'utf8')).trim();
  const login = await fetch(new URL('/auth/v1/token?grant_type=password', api), {
    method: 'POST', redirect: 'error',
    headers: { apikey: config.SUPABASE_PUBLISHABLE_KEY, 'content-type': 'application/json' },
    body: JSON.stringify({ email: 'p03-student@student.riphahsahiwal.edu.pk', password }),
  });
  assert.ok(login.ok, 'Synthetic login failed');
  const session = await login.json();
  const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
  const browser = await chromium.launch({ ...(process.env.CHROME_EXECUTABLE ? {executablePath:process.env.CHROME_EXECUTABLE} : {channel:'chrome'}),
    args: ['--disable-dev-shm-usage', '--enable-unsafe-swiftshader'] });
  const server = http.createServer(async (request, response) => {
    try {
      const pathname = new URL(request.url, 'http://localhost').pathname;
      const file = await fs.realpath(path.join(root, pathname === '/' ? 'index.html' : pathname));
      if (!file.startsWith(root + path.sep)) return response.writeHead(403).end();
      const data = await fs.readFile(file);
      const mime = {'.js':'application/javascript','.html':'text/html','.wasm':'application/wasm','.json':'application/json'};
      response.writeHead(200, { 'content-type': mime[path.extname(file)] || 'application/octet-stream' }).end(data);
    } catch { response.writeHead(404).end(); }
  });
  try {
    await new Promise((resolve, reject) => { server.once('error', reject); server.listen(0, '127.0.0.1', resolve); });
    const origin = 'http://127.0.0.1:' + server.address().port;
    const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
    page.setDefaultTimeout(25000);
    await page.route('**/*', route => {
      const url = new URL(route.request().url());
      return [origin, api.origin].includes(url.origin) || ['blob:', 'data:'].includes(url.protocol)
        ? route.continue() : route.abort();
    });
    await page.addInitScript(({ origin, session }) => {
      if (location.origin === origin) localStorage.setItem('sb-127-auth-token', JSON.stringify(session));
    }, { origin, session });
    const click = name => page.getByRole('button', {name, exact: true}).first().click();
    async function openDraft() {
      await page.goto(origin);
      const semantics = page.locator('flt-semantics-placeholder');
      await semantics.waitFor({state: 'attached'});
      await semantics.evaluate(control => control.click());
      await click('Write a post');
      await page.getByText(community, {exact: true}).first().click();
      await page.getByText('New post', {exact: true}).first().waitFor({state:'attached'});
    }
    await openDraft();
    const bytes = await page.evaluate(() => ['#21684a', '#a66d2a'].map((color, index) => {
      const canvas = document.createElement('canvas');
      canvas.width = index ? 60 : 100;
      canvas.height = index ? 100 : 60;
      const graphics = canvas.getContext('2d');
      graphics.fillStyle = color;
      graphics.fillRect(0, 0, canvas.width, canvas.height);
      return canvas.toDataURL('image/png').split(',')[1];
    }));
    const picker = page.waitForEvent('filechooser');
    await click('Add photos (0/5)');
    await (await picker).setFiles(bytes.map((data, index) => ({
      name: 'synthetic-' + index + '.png', mimeType: 'image/png', buffer: Buffer.from(data,'base64'),
    })));
    await page.getByRole('button',{name:'Add photos (2/5)'}).waitFor();
    await click('Save and exit');
    await page.getByRole('button',{name:'Save and exit',exact:true}).waitFor({state:'detached'});
    console.log('Saved two selected images.');
    await openDraft();
    await page.getByRole('button',{name:'Add photos (2/5)'}).waitFor();
    console.log('Recovered the image-only draft.');
    await click('Preview post');
    await click('Open image 1 of 2');
    await page.getByRole('button',{name:'Close photo viewer'}).waitFor();
    await page.keyboard.press('ArrowRight');
    await page.getByRole('button',{name:/^Next photo/,disabled:true}).first().waitFor({state:'attached'});
    await page.keyboard.press('Escape');
    await page.getByRole('button',{name:'Open image 2 of 2',exact:true}).waitFor();
    console.log('Verified viewer and restored position.');
    let submissions = 0, operation, confirmed = false, reconciled = false;
    await page.route(api.origin + '/functions/v1/campus', async route => {
      const request = route.request().postDataJSON();
      if (!['submitDraft','resolveDraft'].includes(request?.action)) return route.fallback();
      const response = await route.fetch({maxRedirects:0});
      const result = response.ok() && await response.json();
      if (request.action === 'submitDraft' && result.confirmed === true) {
        submissions++;
        operation = request.data.operation;
        confirmed = true;
        return route.abort('connectionreset');
      }
      if (confirmed && request.data.operation === operation && result.confirmed === true) reconciled = true;
      return route.fulfill({response});
    });
    const dropped = page.waitForEvent('requestfailed', {predicate: req =>
      req.url() === api.origin + '/functions/v1/campus' && req.postDataJSON()?.action === 'submitDraft'});
    await click('Publish');
    await dropped;
    await page.getByRole('button',{name:'Keep editing',exact:true,disabled:false}).waitFor();
    console.log('Dropped the server acknowledgement.');
    assert.ok(confirmed, 'The test requires an actual server commit');
    await openDraft();
    await click('Check publication');
    await page.getByText('New post',{exact:true}).first().waitFor({state:'detached'});
    assert.equal(submissions, 1);
    assert.ok(reconciled, 'Expected the same operation and confirmed receipt');
    console.log('PASSED production image decoding, SQLite recovery, gallery keyboard return and single-submit receipt reconciliation');
  } finally {
    await browser.close();
    if (server.listening) await new Promise(resolve => server.close(resolve));
  }
}
main().catch(error => { console.error('Production UI check failed:', error.name, String(error.message).split('\n').filter(line => !/https?:|token|password|apikey/i.test(line)).slice(0,4).join(' ')); process.exitCode = 1; });
