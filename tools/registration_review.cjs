// Production Flutter entry through the guarded loopback launcher. Log only catalog metadata.
const assert = require('node:assert/strict');
const path = require('node:path');
module.exports = async function ({
  group,
  launch,
  label,
  page,
  dir,
  api,
  work,
  anchoredReview = false,
  duplicateReview = null
}) {
  let step = group;
  try {
    const text = s => page().getByText(s, {
      exact: true
    }).or(page().getByLabel(s, {
      exact: true
    })).first();
    async function position(loc) {
      const p = page();
      for (let i = 0; i < 30; i++) {
        const v = p.viewportSize(),
          r = await loc.first().boundingBox({
            timeout: 250
          }).catch(() => null);
        if (r && r.y >= 0 && r.y + Math.min(42, r.height) <= v.height) return;
        await p.mouse.move(v.width * .56, v.height * .66);
        await p.mouse.wheel(0, r ? Math.max(-600, Math.min(600, r.y - v.height * .3)) : i === 15 ? -16000 : 440);
        await p.waitForTimeout(125);
      }
      throw Error('Control outside Flutter viewport');
    }
    async function tap(s) {
      step = 'open ' + s;
      const l = label(s);
      await position(l);
      await l.first().evaluate(e => (e.closest('[role=button]') || e).click());
    }
    async function shot(name) {
      await page().waitForTimeout(250);
      await page().screenshot({
        path: path.join(dir, name + '.png')
      });
      console.log('Captured', name);
    }
    if (group === 'registration-baseline') {
      for (const [kind, title] of [['department', 'Department'], ['session', 'Admission session']]) {
        let observed,
          failed = false;
        await launch(null, false, async p => {
          p.on('request', r => {
            if (r.url().endsWith('/rpc/campus_cms_options')) observed = r.postDataJSON()?.kind_name;
          });
          p.on('requestfailed', r => {
            if (r.url().endsWith('/rpc/campus_cms_options')) failed = true;
          });
        });
        await tap('New here? Create an account');
        await tap('Select ' + title.toLowerCase());
        await page().waitForTimeout(600);
        assert.equal(observed, kind);
        await shot(kind + '-original');
        console.log('Observed actual catalog opening', kind, 'transport failed', failed, 'retry visible', (await label('Retry').count()) > 0);
        // A pending transport is a separate experiment from a refused connection.
        let waiting;
        await page().route('**/rpc/campus_cms_options', r => {
          waiting = r;
        });
        await tap('Cancel');
        await tap('Select ' + title.toLowerCase());
        await page().waitForTimeout(9500);
        assert.ok(waiting);
        assert.equal(await label('Retry').count(), 0);
        await shot(kind + '-pending');
        console.log('Observed', kind, 'pending request still loading after 9.5 seconds without Retry');
        await waiting.abort();
      }
      return;
    }
    const {
      randomBytes,
      randomInt
    } = require('node:crypto');
    const fs = require('node:fs');
    const events = [];
    const catalogRequests = [];
    let hold = false,
      heldRoute,
      layoutErrors = 0;
    await launch(null, false, async p => {
      p.on('console', m => {
        if (/overflowed by .*pixels|EXCEPTION CAUGHT BY WIDGETS LIBRARY/.test(m.text())) layoutErrors++;
      });
      p.on('request', r => {
        if (r.method() !== 'POST' || !r.url().includes('/rest/v1/rpc/campus_')) return;
        const data = r.postDataJSON();
        catalogRequests.push({kind: data.kind_name, key: JSON.stringify([
          new URL(r.url()).pathname, data.kind_name, data.parent, data.historical,
          data.page_offset, data.search_text,
        ])});
      });
      p.on('response', r => {
        if (r.request().method() !== 'POST' || !r.url().includes('/rest/v1/rpc/campus_')) return;
        const op = r.request().postDataJSON();
        const entry = {
          kind: op.kind_name,
          status: r.status()
        };
        events.push(entry);
      });
      await p.route('**/rpc/campus_cms_options', r => {
        if (hold) {
          heldRoute = r;
          return;
        }
        return r.continue();
      });
    });
    const p = page(),
      byName = s => p.getByRole('button', {
        name: new RegExp(s, 'i')
      }).or(p.getByText(s, {
        exact: false
      })).first();
    async function visible(loc) {
      await position(loc);
      await loc.first().waitFor({
        state: 'visible'
      });
    }
    async function choose(button, option, capture) {
      await tap(button);
      step = 'choose ' + option;
      const item = anchoredReview ? p.locator('[flt-semantics-identifier^=registration-]').getByText(option, {exact: false}).first() : byName(option);
      await visible(item);
      if (capture) await shot(capture);
      await item.click();
      await (anchoredReview ? p.locator('[flt-semantics-identifier^=registration-]') : label('Cancel')).waitFor({
        state: 'detached'
      });
    }
    async function fill(control, value) {
      step = 'focus ' + String(control).slice(0, 100);
      await visible(control);
      await control.click();
      await p.waitForFunction(() => document.activeElement?.matches('input,textarea'));
      await p.waitForTimeout(140);
      await p.keyboard.press('ControlOrMeta+a');
      await p.keyboard.insertText(value);
      await p.waitForFunction(v => document.activeElement?.value === v, value, {
        timeout: 5000
      });
      await p.keyboard.press('Tab');
    }
    const input = s => p.getByRole('textbox', {
      name: new RegExp(s, 'i')
    }).first();
    const resize = async (w, h) => {
      await p.setViewportSize({
        width: w,
        height: h
      });
      await p.waitForTimeout(400);
    };
    const top = async () => {
      const v = p.viewportSize();
      await p.mouse.move(v.width * .52, v.height * .5);
      await p.mouse.wheel(0, -12000);
      await p.waitForTimeout(300);
    };
    const catalogMeta = () => events.map(e => e.kind + ' ' + e.status).join(', ');
    await label('Log in').waitFor({
      state: 'visible'
    });
    if (group === 'registration-student') {
      for (const [w, h] of [[1440, 900], [768, 1024], [390, 844]]) {
        await resize(w, h);
        await shot('login-' + w);
      }
      await resize(1440, 900);
    }
    await resize(1440, 900);
    await tap('New here? Create an account');
    if (group === 'registration-department') {
      await tap('Select degree program');
      const all = byName('All departments');
      await visible(all);
      await all.click();
      const filter = p.getByRole('button', {
        name: 'Test · Design',
        exact: true
      }).or(text('Test · Design')).first();
      await visible(filter);
      await shot('department-filter-menu');
      await filter.click();
      const program = byName('Test · Interaction Design');
      await visible(program);
      assert.equal(await p.getByText('Test · Software Engineering', {
        exact: true
      }).count(), 0);
      await program.click();
      await visible(text('Department · Test · Design'));
      assert.ok(events.some(r => r.kind === 'department' && r.status === 200));
      console.log('PASSED optional department filter loaded real departments and narrowed the degree choices');
      return;
    }
    if (group === 'registration-retry') {
      hold = true;
      await tap('Select admission session');
      await visible(label('Retry'));
      assert.ok(heldRoute);
      await shot('catalog-error-retry');
      hold = false;
      await heldRoute.abort();
      await tap('Retry');
      const option = byName('Test · Fall 2024');
      await visible(option);
      await shot('restored-session-menu');
      await option.click();
      assert.ok(events.some(r => r.kind === 'session' && r.status === 200));
      console.log('PASSED stalled public session request became actionable, Retry loaded real authorized choices', catalogMeta());
      return;
    }
    const alumni = group === 'registration-alumni',
      duplicate = group === 'registration-duplicate';
    const otpReview = group === 'registration-otp';
    assert.ok(alumni || duplicate || otpReview || group === 'registration-student');
    const after = duplicateReview === '12d-after';
    const role = alumni ? 'alumni' : 'student';
    if (alumni) await tap('Alumni');
    if (!duplicate && !otpReview) {
      for (const [w, h] of [[1440, 900], [768, 1024], [390, 844]]) {
        await resize(w, h);
        await top();
        await shot(role + '-registration-' + w);
      }
      await resize(1440, 900);
    }
    await fill(input('Full name'), alumni ? 'Synthetic Alumni Reviewer' : 'Synthetic Student Reviewer');
    const email = 'review-b1-' + Date.now() + '@' + (alumni ? 'campconnect.invalid' : 'student.riphahsahiwal.edu.pk');
    await fill(input(alumni ? 'Personal email' : 'University email'), email);
    await choose('Select admission session', 'Test · Fall 2024', (!alumni && !duplicate && !otpReview) || after ? 'admission-session-menu' : null);
    await choose('Select degree program', 'Test · Software Engineering', (!alumni && !duplicate && !otpReview) || after ? 'degree-program-menu' : null);
    await visible(text('Department · Test · Computing'));
    assert.ok(events.some(e => e.kind === 'department' && e.status === 200));
    const suffix = input('four-digit registration number');
    const claimed = duplicate ? JSON.parse(fs.readFileSync(path.join(work, 'phase08a-render.json'))).number : null;
    const number = claimed ?? String(randomInt(1000, 10000));
    await fill(suffix, otpReview ? number : (claimed ?? '0044'));
    if (after) {
      await visible(suffix);
      await shot('combined-cms');
    }
    if (!alumni && !duplicate && !otpReview) {
      const count = events.length;
      const requestCount = catalogRequests.length;
      await choose('Test · Software Engineering', 'Test · Interaction Design');
      await visible(text('Department · Test · Design'));
      await visible(p.getByLabel(/F24-BSCS-/).or(p.getByText('F24-BSCS-', {
        exact: true
      })).first());
      await choose('Test · Interaction Design', 'Test · Software Engineering');
      await choose('Test · Fall 2024', 'Test · Spring 2025');
      await visible(p.getByText('S25-BSSE-', {
        exact: true
      }).or(p.getByLabel(/S25-BSSE-/)).first());
      await choose('Test · Spring 2025', 'Test · Fall 2024');
      await visible(p.getByText('F24-BSSE-', {
        exact: true
      }).or(p.getByLabel(/F24-BSSE-/)).first());
      if (anchoredReview) {
        const known = new Set(catalogRequests.slice(0, requestCount).map(r => r.key));
        const newRequests = catalogRequests.slice(requestCount);
        for (const request of newRequests) {
          assert.equal(request.kind, 'semester', 'Only the newly selected degree needs a dependent catalog');
          assert.ok(!known.has(request.key), 'A warm catalog was fetched twice');
          known.add(request.key);
        }
        assert.ok(newRequests.length <= 1, 'At most one previously unseen semester catalog is expected');
      } else {
        assert.equal(events.length, count, 'Reopening warm catalogs made another request');
      }
      assert.equal(await p.getByText('Generated CMS ID').count(), 0);
      for (const [w, h] of [[1440, 900], [390, 844]]) {
        await resize(w, h);
        await visible(suffix);
        await shot('combined-cms-' + w);
      }
      await resize(1440, 900);
      console.log('PASSED session prefix change with cached options, exact four-digit suffix and derived department');
    }
    if (alumni) await fill(input('Graduation year'), '2025');else await choose('Select semester', 'Term 4');
    if (!duplicate && !otpReview) await fill(suffix, number);
    const password = randomBytes(15).toString('base64url') + 'a9!';
    for (const name of ['Password', 'Confirm password']) {
      await fill(p.getByLabel(new RegExp('^' + name + '(?:\\s|,|$)', 'i')).first(), password);
    }
    const consent = p.getByRole('checkbox', {
      name: /I agree/
    });
    await visible(consent);
    await consent.evaluate(el => el.click());
    if (!duplicate && !otpReview) {
      await resize(1440, 1800);
      await top();
      await shot(role + '-completed-form');
      await resize(1440, 900);
    }
    if (after) {
      // A real offline browser has no connection to Auth; restore it for the
      // controlled rejection and recovery against the unchanged local stack.
      await p.context().setOffline(true);
      try {
        await tap('Continue');
        await top();
        await visible(p.getByText(/Unable to connect|service is temporarily unavailable/i).first());
      } finally {
        await p.context().setOffline(false);
      }
      console.log('PASSED offline submit showed retryable service feedback and ended loading');
      // Exercise the SDK's 5xx branch separately from the real HTTP 409 below.
      const signupRoute = url => url.origin === api.origin && url.pathname === '/auth/v1/signup';
      const unavailable = route => route.request().method() !== 'POST' ? route.fallback() :
        route.fulfill({status:503,headers:{'access-control-allow-origin':'*','content-type':'application/json'},
        body:JSON.stringify({code:'unexpected_failure',message:'Synthetic upstream diagnostic'})});
      await p.route(signupRoute, unavailable);
      try {
        const fault = p.waitForResponse(r=>r.request().method()==='POST' && r.url().includes('/auth/v1/signup') && r.status()===503);
        fault.catch(()=>{});
        await tap('Continue');
        await fault;
        step='inspect SDK feedback after HTTP 503';
        await top();
        const serviceText=p.getByText(/registration service is temporarily unavailable/i).or(p.getByLabel(/registration service is temporarily unavailable/i)).first();
        await serviceText.waitFor({state:'attached',timeout:15000}).catch(async e=>{
          console.error('HTTP 503 observed; connection feedback visible', await p.getByText(/Unable to connect/i).count()>0);
          throw e;
        });
        await visible(text('The registration service is temporarily unavailable. Please try again.'));
        assert.equal(await p.getByText('Synthetic upstream diagnostic').count(),0);
      } finally {
        await p.unroute(signupRoute, unavailable);
      }
      console.log('PASSED injected HTTP 503 displayed distinct service feedback and suppressed upstream diagnostic');
    }
    const reply = p.waitForResponse(r => r.request().method() === 'POST' && r.url().includes('/auth/v1/signup'), {
      timeout: 18000
    });
    reply.catch(() => {});
    await tap('Continue');
    step = 'observe signup';
    const result = await reply,
      form = result.request().postDataJSON().data.registration;
    assert.equal(form.registrationNumber, number);
    assert.equal(form.cmsId, 'F24-BSSE-' + number);
    assert.ok(form.departmentId && form.programId && form.admissionSessionId);
    if (after) {
      const rejection = 'Registration could not continue. Check your registration details or contact campus support.';
      assert.equal(result.status(), 409);
      await top();
      await visible(text(rejection));
      await shot('duplicate-rejection');
      const correction = JSON.parse(fs.readFileSync(path.join(work, 'phase12d-render.json'))).number;
      await fill(suffix, correction);
      await visible(suffix);
      await shot('corrected-details');
      const nextReply = p.waitForResponse(r => r.request().method() === 'POST' && r.url().includes('/auth/v1/signup'));
      await tap('Continue');
      const recovered = await nextReply;
      assert.equal(recovered.status(), 200);
      const submitted = recovered.request().postDataJSON();
      assert.equal(submitted.email, email);
      assert.deepEqual(submitted.data.registration, {...form, registrationNumber:correction, cmsId:'F24-BSSE-'+correction});
      await visible(text('Verify your email'));
      await shot('permitted-signup');
      console.log('PASSED real signup HTTP 409, permitted fields retained, same applicant corrected suffix, HTTP 200 and email verification screen');
    } else if (duplicate) {
      step = 'duplicate feedback, HTTP ' + result.status();
      if (duplicateReview === '12d-before') assert.equal(result.status(), 500);
      else assert.ok([400, 409, 422, 500].includes(result.status()), 'Expected documented Auth signup response');
      const feedback = p.getByText(/CMS ID may already be reserved|CMS identifier already reserved|Check your registration details or contact campus support/i).or(p.getByLabel(/CMS ID may already be reserved|CMS identifier already reserved|Check your registration details or contact campus support/i)).first();
      await top();
      await visible(feedback);
      console.log('PASSED registration UI displayed non-identifying feedback after signup HTTP', result.status(), '; see the protected 409 and ownership check for integrity evidence');
    } else {
      assert.ok(result.ok(), 'Registration returned HTTP ' + result.status());
      await text('Verify your email').waitFor({
        state: 'attached'
      });
      if (otpReview) {
        step = 'locate code entry';
        const field = input('Verification code');
        await visible(field);
        step = 'read expiry';
        await text('Code expires in').waitFor({ state: 'attached' });
        assert.equal(await p.getByRole('textbox').count(), 1);
        for (const [width, height] of [[1440, 900], [390, 844]]) {
          await resize(width, height);
          await top();
          await shot('verify-email-' + width);
        }
        // Wait for the real server's resend interval. Use only the new message
        // for this specific synthetic recipient and never log or capture its code.
        await resize(1440, 900);
        step = 'wait for resend interval';
        const resend = p.getByRole('button', { name: 'Resend code', exact: true });
        await resend.waitFor({ state: 'attached', timeout: 70000 });
        const sent = Date.now();
        step = 'request a new code';
        const authResponse = endpoint => p.waitForResponse(response =>
          response.request().method() === 'POST' &&
          new URL(response.url()).pathname === '/auth/v1/' + endpoint);
        const reply = authResponse('resend');
        await resend.click();
        assert.ok((await reply).ok());
        await text('A new verification code has been requested.').waitFor({ state: 'attached' });
        const { execFileSync } = require('node:child_process');
        const script = "import runpy,sys;m=runpy.run_path('tools/phase03.py');print(m['settings'](m['workspace'](sys.argv[1]))['MAILPIT_URL'])";
        const mail = execFileSync('python3', ['-c', script, path.basename(work)], { encoding: 'utf8' }).trim();
        assert.ok(['localhost', '127.0.0.1', '[::1]'].includes(new URL(mail).hostname));
        const { otpFor } = await import('../supabase/integration/transport.mjs');
        step = 'read the new local message';
        const token = await otpFor({ MAILPIT_URL: mail }, email, sent, new Set());
        step = 'submit the emailed code';
        await field.click();
        await p.waitForFunction(() => document.activeElement?.matches('input,textarea'));
        await p.keyboard.insertText(token);
        const verified = authResponse('verify');
        await p.keyboard.press('Enter');
        assert.equal((await verified).status(), 200);
        await text('Verify your email').waitFor({ state: 'detached' });
        console.log('PASSED signup countdown, cooldown, real resend, recipient mailbox, pasted code and server verification');
      }
      console.log('PASSED', role, 'submitted via live Auth; verified registration payload and email verification route', result.status());
    }
    assert.equal(layoutErrors, 0, 'Browser detected a Flutter layout error');
    console.log('PASSED public catalog HTTP responses', catalogMeta());
  } catch (error) {
    console.error('FAILED registration review', step, error.name, (error.stack || '').match(/registration_review\.cjs:\d+/)?.[0]);
    throw error;
  }
};
