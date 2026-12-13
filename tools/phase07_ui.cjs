// Render the Flutter production entry using only the explicitly owned test stack.
const fs = require('node:fs'),
  path = require('node:path'),
  http = require('node:http'),
  assert = require('node:assert/strict');
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const [stack, group = 'public'] = process.argv.slice(2);
assert.match(stack, /^campconnect-p03-[a-f0-9]{16}$/);
const work = path.resolve('.phase03', stack),
  marker = JSON.parse(fs.readFileSync(path.join(work, 'owner.json')));
assert.equal(marker.name, stack);
assert.equal(marker.purpose, 'disposable-synthetic');
const cfg = JSON.parse(fs.readFileSync(path.join(work, 'test.json'))),
  api = new URL(cfg.SUPABASE_URL);
assert.equal(api.hostname, '127.0.0.1');
assert.equal(api.protocol, 'http:');
const password = fs.readFileSync(path.join(work, 'fixture-password'), 'utf8');
const phase = group.startsWith('p11-') ? '11' : group.startsWith('p10-') ? '10' : group === 'p09b-recovery' ? '09B' : group.startsWith('p09-') ? '09' : group.startsWith('cms-') ? '08A' : group.startsWith('p08-') ? '08' : '07';
const root = path.resolve('build/phase' + phase.toLowerCase() + '-web'),
  dir = path.resolve('Documentation/Phase' + phase + '/screenshots');
const server = http.createServer((req, res) => {
  let file = path.resolve(root, '.' + new URL(req.url, 'http://localhost').pathname);
  if (file === root) file = path.join(root, 'index.html');
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile())
    return res.writeHead(404).end();
  res.setHeader(
    'content-type',
    {
      '.js': 'application/javascript',
      '.mjs': 'application/javascript',
      '.html': 'text/html',
      '.wasm': 'application/wasm',
      '.json': 'application/json',
    }[path.extname(file)] || 'application/octet-stream',
  );
  fs.createReadStream(file).pipe(res);
});
async function auth(p, body) {
  const r = await fetch(new URL(p, api), {
    method: 'POST',
    redirect: 'error',
    headers: { apikey: cfg.SUPABASE_PUBLISHABLE_KEY, 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
  assert.ok(r.ok, 'Auth HTTP ' + r.status);
  return r.json();
}
let browser, page, step;
async function launch(email, large = false, beforeNavigate) {
  if (page) await page.close();
  page = await browser.newPage({ viewport: { width: 1440, height: 960 }, reducedMotion: 'reduce' });
  page.setDefaultTimeout(45000);
  await page.route('**/*', (r) => {
    const u = new URL(r.request().url());
    return ['127.0.0.1', 'localhost'].includes(u.hostname) || ['blob:', 'data:'].includes(u.protocol)
      ? r.continue()
      : r.abort();
  });
  await page.route('**/flutter_bootstrap.js', async (r) => {
    if (large) await page.evaluate(() => (document.documentElement.style.fontSize = '32px'));
    await r.continue();
  });
  if (email) {
    const session = await auth('/auth/v1/token?grant_type=password', { email, password });
    await page.addInitScript(
      (v) => localStorage.setItem('sb-127-auth-token', JSON.stringify(v)),
      session,
    );
  }
  if (beforeNavigate) await beforeNavigate(page);
  await page.goto('http://127.0.0.1:' + server.address().port);
  const enable = page.locator('flt-semantics-placeholder');
  await enable.waitFor({ state: 'attached', timeout: 60000 });
  await enable.evaluate((e) => e.click());
}
function label(s) {
  return page
    .getByRole('button', { name: s, exact: true })
    .or(
      page
        .getByRole('menuitem', { name: s, exact: true })
        .or(page.getByRole('checkbox', { name: s, exact: true })),
    )
    .or(page.getByText(s, { exact: true }))
    .first();
}
async function click(s) {
  step = 'open ' + s;
  await label(s).click();
}
async function shot(name, marker, position) {
  step = name;
  await marker.first().waitFor({ state: 'attached', timeout: 28000 });
  for (const [w, h, v] of [
    [1440, 960, 'desktop'],
    [390, 844, 'mobile'],
  ]) {
    await page.setViewportSize({ width: w, height: h });
    await page.waitForTimeout(450);
    if (position) await position(w, h);
    await page.screenshot({ path: path.join(dir, name + '-' + v + '.png') });
  }
  await page.setViewportSize({ width: 1440, height: 960 });
  console.log('Captured', name);
}
async function input(name, value) {
  const control = page.getByRole('textbox', { name: new RegExp(name, 'i') }).first();
  await control.click();
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(value);
  await page.waitForFunction(
    (expected) =>
      [...document.querySelectorAll('input,textarea')].some((input) => input.value === expected),
    value,
  );
}
async function main() {
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  browser = await chromium.launch({
    executablePath: process.env.CHROME_EXECUTABLE || '/opt/google/chrome/chrome',
    headless: true,
    args: ['--disable-dev-shm-usage', '--enable-unsafe-swiftshader'],
  });
  const student = 'p03-student@student.riphahsahiwal.edu.pk';
  if (phase==='11') return require('./phase11_ui.cjs')({group,launch,shot,auth,api,key:cfg.SUPABASE_PUBLISHABLE_KEY,work,dir,label,input,page:()=>page});
  if (phase === '10') return require('./phase10_ui.cjs')({group,launch,auth,api,key:cfg.SUPABASE_PUBLISHABLE_KEY,work,dir,label,input,page:()=>page});
  if (phase === '09B') return require('./phase09b_ui.cjs')({launch,shot,label,input,auth,password,api,key:cfg.SUPABASE_PUBLISHABLE_KEY,stack,page:()=>page});
  if (phase === '09') return require('./phase09_ui.cjs')({group,launch,shot,label,click,input,work,page:()=>page});
  if (phase === '08A') {
    return require('./phase08a_ui.cjs')({ group, launch, shot, label, click, input, work, page: () => page });
  }
  const synthetic = JSON.parse(fs.readFileSync(path.join(work, 'phase07-render.json')));
  if (phase === '08') {
    return require('./phase08_ui.cjs')({ group, launch, shot, label, click, input, auth, password, student, synthetic,
      work, dir, api, page: () => page });
  }
  if (group === 'public' || group === 'otp') {
    if (group === 'public') {
      await launch();
      await shot('login', label('Welcome back'));
      for (const [width, height, name] of [
        [320, 740, 'compact'],
        [768, 1024, 'tablet'],
      ]) {
        await page.setViewportSize({ width, height });
        await page.keyboard.press('Tab');
        await page.waitForTimeout(250);
        await page.screenshot({ path: path.join(dir, 'login-' + name + '.png') });
      }
      await page.setViewportSize({ width: 1440, height: 960 });
      await click('New here? Create an account');
      await shot('student-registration', page.getByRole('textbox', { name: /University email/ }));
      await click('Alumni');
      await shot('alumni-registration', page.getByRole('textbox', { name: /Personal email/ }));
      await launch();
      await click('Forgot password?');
      await shot('recovery-request', label('Send recovery code'));
      await input('Email address', student);
      await click('Send recovery code');
      await shot('password-reset', label('Update password'));
    }
    const email = 'p07-render-' + Date.now() + '@student.riphahsahiwal.edu.pk';
    await auth('/auth/v1/signup', {
      email,
      password,
      data: {
        registration: {
          category: 'Student',
          cmsId: 'capture-' + Date.now(),
          name: 'Synthetic applicant',
          department: 'Computing',
          degree: 'Software Engineering',
          semester: 2,
          acceptPolicies: true,
        },
      },
    });
    await launch();
    // Flutter Web exposes a semantics input and a focused editing host.
    // Traverse the real form so editing is committed before activating sign in.
    await page
      .getByRole('textbox', { name: /Email address/i })
      .first()
      .click();
    await page.keyboard.type(email, { delay: 18 });
    await page.keyboard.press('Tab');
    await page.keyboard.type(password, { delay: 18 });
    await page.keyboard.press('Tab');
    await click('Log in');
    await shot('otp', label('Verify email'));
    await input('Verification code', '000000');
    await click('Verify email');
    await shot('otp-invalid', page.getByText(/code is invalid or has expired/));
    await launch(null, true);
    await shot('login-large-text', label('Welcome back'));
  } else if (group === 'status') {
    for (const [name, email, marker] of [
      ['pending', 'p03-pending@campconnect.invalid', 'Pending Admin Review'],
      ['needs-information', synthetic.info, 'Needs Information'],
      ['rejected', 'p03-rejected@campconnect.invalid', 'Rejected'],
      ['suspended', 'p03-suspended@student.riphahsahiwal.edu.pk', 'Suspended'],
    ]) {
      await launch(email);
      await shot(name, label(marker));
      if (name === 'needs-information') {
        await click('View private evidence');
        await shot('secure-evidence', label('Private verification evidence'));
      }
    }
  } else if (group === 'member' || group === 'member-detail') {
    if (group === 'member')
      for (const [name, mail] of [
        ['student', student],
        ['alumni', synthetic.approved],
      ]) {
        await launch(mail);
        await click('Profile');
        await shot(name + '-profile', label('Edit profile'));
        if (name === 'student') {
          await click('Edit profile');
          await shot('edit-profile', label('Save profile'));
          await page.keyboard.press('Escape');
          await launch(mail);
          await click('Settings');
          await shot('settings-privacy', label('Account security'));
        }
      }
    await launch(student);
    await click('Explore');
    await click('People');
    await click('View profile');
    await shot('member-profile', page.getByRole('group', { name: /Start a conversation/ }));
  } else if (group === 'admin') {
    await launch('p03-admin@campconnect.invalid');
    await page.getByRole('button', { name: /pending alumni applications/ }).click({ timeout: 60000 });
    await shot('verification-queue', label('Take review'));
    const assign = page.getByRole('button', { name: 'Take review' }).first();
    await assign.click();
    await click('Request information');
    await shot('assigned-review-decision', label('Select corrections'));
  }
}
main()
  .catch(async (e) => {
    const safeReason=['Discussion fixture unavailable','Reply controls unavailable','Album outside viewport'].includes(e.message) ? e.message : e.name;
    console.error('Capture failed', step, safeReason);
    if (phase === '09B') {
      console.error('Recovery runner location',String(e.stack).match(/phase09b_ui.cjs:\d+/)?.[0]??'setup');
    }
    if ((phase==='09' || phase==='09B') && page) {
      // Only allowlisted UI labels and structure, never input values or Auth data.
      const terms=['Home','Communities','Groups','My groups','Discover','Login','Sign in','Groups unavailable','Retry','Loading groups','General Campus','Requests and suggestions','Memberships and suggestions','New post','Community directory','Search all groups','Open discussion','Preview','Campus album','permission','Error','Select account','replies','Discussion unavailable','Cannot verify access','Refresh discussion','reconnecting','Log out','Password','Checking access','Back','Loading discussions','Retry','Recovery studio'];
      const counts=await page.evaluate(words=>Object.fromEntries(words.map(w=>[w,Array.from(document.querySelectorAll('flt-semantics')).filter(el=>[(el.getAttribute('aria-label')||''),(el.textContent||'')].some(t=>t.toLowerCase().includes(w.toLowerCase()))).length]).filter(e=>e[1]>0)),terms).catch(()=>({}));
      console.log('Visible semantics markers',JSON.stringify(counts));
    }
    process.exitCode = 1;
  })
  .finally(async () => {
    if (browser) await browser.close();
    server.close();
  });
