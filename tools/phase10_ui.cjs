// Imported by the shared production-entry runner after its loopback/owner checks.
const fs = require('node:fs'),
  path = require('node:path'),
  assert = require('node:assert/strict');
module.exports = async ({
  group,
  launch,
  auth,
  api,
  key,
  work,
  dir,
  label,
  input,
  page
}) => {
  const student = 'p03-student@student.riphahsahiwal.edu.pk',
    alumni = 'p03-alumni@campconnect.invalid';
  const sample = JSON.parse(fs.readFileSync(path.join(work, 'phase10-render.json')));
  const mode = group.slice(4);
  const sizes = [[360, 800], [390, 844], [768, 1024], [1024, 768], [1440, 900], [1920, 1080]];
  let step = 'open Home';
  const markers = s => page().getByText(s, {
    exact: false
  }).or(page().getByLabel(s, {
    exact: false
  })).first();
  const clickMatch = async loc => loc.evaluate(el => (el.closest('[role="button"],[role="radio"],[role="checkbox"]') ?? el).click());
  const button = s => page().getByRole('button', {
    name: s,
    exact: true
  }).or(label(s)).first();
  const tap = async s => {
    step = 'open ' + s;
    await button(s).click({
      timeout: 10000
    });
  };
  async function snap(name, marker) {
    step = name;
    await marker.waitFor({
      state: 'attached',
      timeout: 20000
    });
    await page().waitForTimeout(300);
    await page().screenshot({
      path: path.join(dir, name + '.png')
    });
    console.log('PASSED capture', name);
  }
  async function scrollTo(loc, down = true) {
    const p = page(),
      stop = Date.now() + 26000;
    let passes = 0;
    do {
      const box = await loc.first().evaluate(el => {
        const r = (el.closest('flt-semantics') ?? el).getBoundingClientRect();
        return {
          top: r.top,
          height: r.height
        };
      }, null, {
        timeout: 200
      }).catch(() => null);
      const v = p.viewportSize();
      if (box && box.top >= 48 && box.top < v.height - 8) return;
      const dy = box ? Math.max(-650, Math.min(650, box.top - v.height * .28)) : down ? 320 : -320;
      await p.mouse.move(v.width * .49, v.height * .64);
      await p.mouse.wheel(0, dy);
      await p.waitForTimeout(200);
      if (++passes === 50 && !box) {
        await p.mouse.wheel(0, -35000);
        await p.waitForTimeout(400);
      }
    } while (Date.now() < stop);
    throw Error('Position');
  }
  let errors = 0;
  const setup = async p => {
    p.on('console', m => {
      if (/overflowed by .*pixels/.test(m.text())) errors++;
    });
  };
  try {
    if (mode === 'reconnect') {
      let socket,
        disconnected = false;
      await launch(student, false, async p => {
        await setup(p);
        await p.routeWebSocket('**/realtime/v1/websocket*', ws => {
          if (disconnected) {
            ws.close({
              code: 1012,
              reason: 'Synthetic transport pause'
            });
            return;
          }
          socket = ws;
          ws.connectToServer();
        });
      });
      await markers(sample.singleTitle).waitFor({
        state: 'attached'
      });
      assert.ok(socket);
      disconnected = true;
      socket.close({
        code: 1012,
        reason: 'Synthetic transport pause'
      });
      await snap('reconnecting', markers('Live updates are reconnecting. You can still refresh the feed.'));
      return;
    }
    if (mode === 'revocation') {
      const password = fs.readFileSync(path.join(work, 'fixture-password'), 'utf8');
      const login = email => auth('/auth/v1/token?grant_type=password', {
        email,
        password
      });
      const controller = await login('p03-admin@campconnect.invalid'),
        viewer = await login(student);
      async function command(actor, action, data) {
        const r = await fetch(new URL('/functions/v1/campus', api), {
          method: 'POST',
          redirect: 'error',
          signal: AbortSignal.timeout(20000),
          headers: {
            apikey: key,
            authorization: 'Bearer ' + actor.access_token,
            'content-type': 'application/json'
          },
          body: JSON.stringify({
            action,
            data
          })
        });
        assert.ok(r.ok, action + ' HTTP ' + r.status);
        return r.json();
      }
      const decide = async decision => {
        const m = (await command(controller, 'communityGovernance', {})).memberships.find(m => m.communityId === sample.priv && m.memberId === viewer.user.id);
        await command(controller, 'decideMembership', {
          communityId: sample.priv,
          memberId: viewer.user.id,
          revision: m.revision,
          decision,
          reason: 'Synthetic Home access review.'
        });
      };
      await launch(student, false, setup);
      const p = page();
      // Observe IDs only inside the test process. Never attach a real user payload to an artifact.
      let activeIds = [],
        feedActor;
      p.on('response', async r => {
        if (new URL(r.url()).pathname === '/rest/v1/rpc/campus_home_feed' && r.request().method() === 'POST' && r.request().postDataJSON()?.page_size === 21 && r.ok()) {
          try {
            const token = (await r.request().allHeaders()).authorization?.split(' ')[1];
            const actor = token && JSON.parse(Buffer.from(token.split('.')[1], 'base64url')).sub;
            const rows = await r.json();
            activeIds = rows.map(x => x.id);
            feedActor = actor;
          } catch {}
        }
      });
      await markers(sample.singleTitle).waitFor({
        state: 'attached'
      });
      await tap('Refresh feed');
      await p.waitForFunction(() => document.visibilityState === 'visible');
      const observe = async fn => {
        const end = Date.now() + 18000;
        while (!fn() && Date.now() < end) await p.waitForTimeout(100);
        assert.ok(fn());
      };
      await observe(() => activeIds.includes(sample.album));
      try {
        await decide('remove');
        await tap('Refresh feed');
        await observe(() => !activeIds.includes(sample.album));
        await markers(sample.albumTitle).waitFor({
          state: 'detached'
        });
        await snap('membership-revoked', markers('Campus feed'));
        await tap('Settings');
        await p.mouse.move(850, 750);
        await p.mouse.wheel(0, 2100);
        await tap('Log out');
        await input('Email address', 'p03-outsider@student.riphahsahiwal.edu.pk');
        await input('Password', password);
        await p.keyboard.press('Tab');
        await Promise.all([p.waitForResponse(r => new URL(r.url()).pathname === '/auth/v1/token' && r.status() === 200), p.getByRole('button', {
          name: 'Log in',
          exact: true
        }).evaluate(el => el.click())]);
        await markers('Campus feed').waitFor();
        await tap('Refresh feed');
        await markers('Loading campus feed…').waitFor({
          state: 'detached'
        });
        await observe(() => feedActor && feedActor !== viewer.user.id);
        assert.ok(!activeIds.includes(sample.album));
        await snap('switched-account', markers('Campus feed'));
      } finally {
        await command(await login(student), 'setCommunityMembership', {
          communityId: sample.priv,
          join: true
        });
        await decide('approve');
      }
      return;
    }
    if (mode === 'retry') {
      let interrupted = true;
      await launch(student, false, async p => {
        await setup(p);
        await p.route('**/rest/v1/rpc/campus_home_feed', async route => {
          const r = route.request();
          if (interrupted && r.method() === 'POST' && r.postDataJSON()?.page_size === 21) return route.abort('internetdisconnected');
          return route.fallback();
        });
      });
      await snap('feed-connection-error', markers('Feed unavailable. Check your connection.'));
      interrupted = false;
      await tap('Retry');
      await markers(sample.noticeTitle).waitFor({
        state: 'attached'
      });
      console.log('PASSED retry restored the authorized feed');
      return;
    }
    if (mode === 'states') {
      let entered, release;
      const arrival = new Promise(ok => entered = ok),
        gate = new Promise(ok => release = ok);
      await launch(student, false, async p => {
        await setup(p);
        await p.route('**/rest/v1/rpc/campus_home_feed', async route => {
          const r = route.request();
          if (r.method() !== 'POST' || r.postDataJSON()?.page_size !== 21) return route.fallback();
          entered();
          await gate;
          return route.fallback();
        });
      });
      await Promise.race([arrival, new Promise((_, reject) => {
        const timer = setTimeout(() => reject(Error('Feed request unavailable')), 20000);
        timer.unref();
      })]);
      await snap('feed-loading', markers('Loading campus feed…'));
      release();
      await markers(sample.noticeTitle).waitFor({
        state: 'attached'
      });
      return;
    }
    let firstFeed;
    await launch(mode === 'alumni' ? alumni : mode === 'empty' ? 'p03-outsider@student.riphahsahiwal.edu.pk' : student, mode === 'large', async p => {
      await setup(p);
      firstFeed = p.waitForResponse(r => new URL(r.url()).pathname === '/rest/v1/rpc/campus_home_feed' && r.request().method() === 'POST' && r.request().postDataJSON()?.page_size === 21 && r.ok());
    });
    const initial = await (await firstFeed).json();
    assert.ok(initial.length > 0);
    const p = page();
    async function olderPage() {
      step = 'load older feed page';
      const more = button('Load more posts');
      await scrollTo(more);
      const next = p.waitForResponse(r => new URL(r.url()).pathname === '/rest/v1/rpc/campus_home_feed' && r.request().method() === 'POST' && r.request().postDataJSON()?.after_id != null && r.ok());
      await more.evaluate(el => el.click());
      const rows = await (await next).json();
      assert.ok(rows.length);
      const caption = row => row.title || row.content;
      const firstCaptions = new Set(initial.slice(0,20).map(caption));
      const olderCaptions = rows.map(caption).filter(value=>value && !firstCaptions.has(value));
      assert.ok(olderCaptions.length, 'Expected distinct older-page captions in the fixture');
      step = 'render older feed page';
      for (let turn=0; turn<48; turn++) {
        const visible = await p.evaluate(captions=>{
          for(const el of document.querySelectorAll('flt-semantics')){
            const rect=el.getBoundingClientRect();
            if(rect.top < 50 || rect.top > innerHeight-30 || rect.height>innerHeight || rect.width===0)continue;
            const text=el.getAttribute('aria-label') || el.textContent || '';
            const match=captions.find(s=>text.includes(s));
            if(match)return match;
          }
          return null;
        },olderCaptions);
        if(visible){
          await snap('feed-pagination',markers(visible));
          console.log('PASSED older page rendered after cursor read');return;
        }
        await p.mouse.move(640,610);await p.mouse.wheel(0,380);await p.waitForTimeout(200);
      }
      throw Error('No distinct older caption visible');
    }
    if (mode === 'pagination') {
      await olderPage();
      return;
    }
    if (mode === 'sizes' || mode === 'alumni' || mode === 'large') {
      for (const [w, h] of mode === 'sizes' ? sizes : mode === 'large' ? [[390, 844], [1440, 900]] : [[390, 844], [1440, 900]]) {
        await p.setViewportSize({
          width: w,
          height: h
        });
        await p.waitForTimeout(450);
        await p.waitForTimeout(900);
        await snap(mode + '-' + w + 'x' + h, markers('Campus feed'));
      }
      assert.equal(errors, 0, 'Flutter overflow reported');
      return;
    }
    if (mode === 'empty') {
      const fresh = p.waitForResponse(r => new URL(r.url()).pathname === '/rest/v1/rpc/campus_home_feed' && r.request().method() === 'POST' && r.request().postDataJSON()?.feed_filter === 'joined' && r.ok());
      await tap('My communities');
      assert.deepEqual(await (await fresh).json(), []);
      await snap('empty-joined-feed', markers('No posts yet'));
      return;
    }
    if (mode === 'search-race') {
      await tap('Search campus');
      let received, release;
      const held = new Promise(ok => received = ok),
        gate = new Promise(ok => release = ok);
      const seen = [];
      await p.route('**/rest/v1/rpc/campus_search', async route => {
        const r = route.request();
        if (r.method() !== 'POST') return route.fallback();
        const term = r.postDataJSON().term;
        seen.push(term);
        if (term !== 'test') return route.fallback();
        const response = await route.fetch();
        assert.ok(response.ok());
        const actual = await response.json();
        assert.ok(actual.length);
        received(actual[0].name);
        await gate;
        return route.fulfill({
          response
        });
      });
      await input('Search campus', 'test');
      const old = await Promise.race([held, new Promise((_, rej) => {
        const t = setTimeout(() => rej(Error('Search was not held')), 18000);
        t.unref();
      })]);
      const field = p.getByRole('textbox', {
        name: /Search campus/
      }).first();
      await field.click();
      await p.keyboard.press('ControlOrMeta+a');
      await p.keyboard.type('absentcampusresult', {
        delay: 14
      });
      await markers('No matching results').waitFor({
        state: 'attached'
      });
      release();
      await p.waitForTimeout(500);
      assert.ok(!(await markers(old).count()));
      assert.ok(seen.includes('absentcampusresult'));
      assert.ok(!seen.some(t => t.length > 0 && t !== 'absentcampusresult' && 'absentcampusresult'.startsWith(t)));
      console.log('PASSED older real member response discarded after debounced replacement');
      return;
    }
    if (mode === 'discovery') {
      await tap('Search campus');
      const searchRead = (section, term) => p.waitForResponse(r => {
        if (new URL(r.url()).pathname != '/rest/v1/rpc/campus_search' || r.request().method() !== 'POST' || !r.ok()) return false;
        const args = r.request().postDataJSON();
        return args.section === section && args.term === term;
      }, {
        timeout: 20000
      }).then(r => r.json());
      const query = async (section, value, action) => {
        step = 'query ' + section + ' length ' + value.length;
        const [rows] = await Promise.all([searchRead(section, value), action()]);
        return rows;
      };
      p.on('response', r => {
        if (new URL(r.url()).pathname === '/rest/v1/rpc/campus_search' && r.request().method() === 'POST') {
          const q = r.request().postDataJSON();
          console.log('Directory read', q.section, 'length', q.term?.length, 'HTTP', r.status());
        }
      });
      const results = await query('People', 'test', () => input('Search campus', 'test'));
      assert.ok(results.length);
      await snap('member-results', markers(results[0].name));
      await tap('Member filters');
      await snap('academic-filters', markers('Select department'));
      // The filter panel collapses automatically when the selected category changes.
      await query('People', sample.label, () => input('Search campus', sample.label));
      const choose = async (section) => {
        const chip = p.getByRole('radio', {name: section, exact: true}).or(button(section)).first();
        const box = await chip.boundingBox({timeout: 1500}).catch(() => null);
        if (box && box.width && box.height) {
          await p.mouse.click(box.x + box.width/2, box.y + box.height/2);
        } else {
          // The test viewport is fixed at 1440 × 960. These are the centers of
          // the rendered Flutter category chips in the production search header.
          await p.mouse.click({Communities: 495, Resources: 602, Projects: 696}[section], 94);
        }
      };
      let termNow = sample.label;
      for (const section of ['Communities', 'Resources', 'Projects']) {
        let rows = await query(section, termNow, () => choose(section));
        if (section === 'Resources') {
          termNow = '';
          rows = await query(section, termNow, async () => {
            const field = p.getByRole('textbox', {name: /Search campus/}).first();
            await field.click();
            await p.keyboard.press('ControlOrMeta+a');
            await p.keyboard.press('Backspace');
          });
        }
        await snap('search-' + section.toLowerCase(), markers(rows[0]?.name ?? 'No matching results'));
      }
      const term = 'No such journal ' + Date.now();
      const none = await query('Projects', term, () => input('Search campus', term));
      assert.equal(none.length, 0);
      await snap('no-search-results', markers('No matching results'));
      return;
    }
    if (mode === 'isolation') {
      const pass = fs.readFileSync(path.join(work, 'fixture-password'), 'utf8');
      let held,
        unlock,
        finished,
        holding = true;
      const arrived = new Promise(ok => held = ok),
        gate = new Promise(ok => unlock = ok),
        done = new Promise(ok => finished = ok);
      await p.route('**/rest/v1/rpc/campus_search', async r => {
        const q = r.request();
        if (q.method() !== 'POST' || q.postDataJSON().section !== 'Joined' || q.postDataJSON().term !== sample.label || !holding) return r.fallback();
        holding = false;
        const response = await r.fetch();
        assert.ok(response.ok());
        assert.ok((await response.json()).some(v => v.id === sample.priv));
        held();
        await gate;
        try {
          await r.fulfill({
            response
          });
        } finally {
          finished();
        }
      });
      await tap('Write a community post');
      await input('Find a joined community', sample.label);
      const timeout = (promise, ms) => Promise.race([promise, new Promise((_, reject) => {
        const t = setTimeout(() => reject(Error('Pending search timeout')), ms);
        t.unref();
      })]);
      await timeout(arrived, 20000);
      await clickMatch(p.getByRole('button', {
        name: /^back$/i
      }).first());
      await tap('Settings');
      await markers('Account security').waitFor({
        state: 'attached'
      });
      await p.mouse.move(800, 780);
      await p.mouse.wheel(0, 2000);
      await tap('Log out');
      await input('Email address', 'p03-outsider@student.riphahsahiwal.edu.pk');
      step='authenticate second account';
      // Commit both edits in Flutter's visible controls. The secure editor
      // is a native password input and need not expose a textbox role.
      await p.keyboard.press('Tab');
      await p.keyboard.type(pass,{delay:15});
      await p.waitForFunction(expected=>[...document.querySelectorAll('input')].some(el=>el.type==='password' && el.value===expected),pass,{timeout:8000});
      await p.keyboard.press('Tab');
      const [signIn]=await Promise.all([p.waitForResponse(r=>new URL(r.url()).pathname==='/auth/v1/token' && r.request().method()==='POST'),
        p.getByRole('button',{name:'Log in',exact:true}).evaluate(el=>el.click())]);
      assert.equal(signIn.status(),200);
      await tap('Write a community post');
      const fresh = p.waitForResponse(r => new URL(r.url()).pathname === '/rest/v1/rpc/campus_search' && r.request().method() === 'POST' && r.request().postDataJSON()?.term === sample.label && r.ok());
      await input('Find a joined community', sample.label);
      assert.deepEqual(await (await fresh).json(), []);
      unlock();
      await timeout(done, 10000);
      await snap('account-switch-pending-search', markers('No matching results'));
      assert.equal(await markers(sample.label + ' Private Campus').count(), 0);
      console.log('PASSED held authorized result cannot populate the second account');
      return;
    }
    if (mode === 'resource-entry') {
      let problem = false;
      const frames = [];
      p.on('console', message => {
        const line = message.text();
        if (/EXCEPTION CAUGHT BY WIDGETS LIBRARY|TypeError:|is not a subtype/.test(line)) problem = true;
        if (problem) {
          const match = line.match(/(?:packages|package:)[^ ()]*\.dart(?:[^\s)]*)?/g);
          if (match) frames.push(...match.slice(0, 3));
        }
      });
      await tap('Resources');
      await markers('Academic resources').waitFor({
        state: 'attached'
      });
      await p.waitForTimeout(1200);
      if (problem) console.log('Flutter widget stack', frames.slice(0, 18));
      assert.ok(!problem, 'Resource entry rendered an exception');
      console.log('PASSED real library entry rendered');
      return;
    }
    if (mode === 'explore') {
      await tap('Explore');
      await snap('explore-people', markers('Member filters'));
      return;
    }
    if (mode === 'feed') {
      await tap('Notices');
      await snap('notices', markers(sample.noticeTitle));
      await tap('My communities');
      await snap('my-communities', markers(sample.singleTitle));
      await tap('All posts');
      await markers(sample.noticeTitle).waitFor({
        state: 'attached'
      });
      await p.waitForTimeout(500);
      for (const [name, title] of [['single-image', sample.singleTitle], ['multiple-images', sample.albumTitle]]) {
        step = 'locate ' + name;
        const loc = markers(title);
        await scrollTo(loc);
        await p.waitForTimeout(850);
        await snap(name, loc);
      }
      const media = p.getByRole('button', {
        name: /Open image 1 of 2/
      }).first();
      await scrollTo(media);
      await media.evaluate(el => el.click());
      await snap('fullscreen-gallery', markers('Photo viewer'));
      await p.keyboard.press('ArrowRight');
      await markers('Image 2 of 2').waitFor({
        state: 'attached'
      });
      await p.keyboard.press('Escape');
      await markers('Photo viewer').waitFor({
        state: 'detached'
      });
      const note = markers(sample.textTitle);
      await scrollTo(note);
      await snap('text-only', note);
      await olderPage();
      return;
    }
    if (mode === 'composer') {
      await tap('Write a community post');
      await input('Find a joined community', sample.label);
      await clickMatch(markers(sample.label + ' Private Campus'));
      await snap('post-composer', markers('New post'));
      return;
    }
    throw Error('Unknown scenario');
  } catch (e) {
    console.error('Phase 10 browser stopped', mode, step, e.name, String(e.stack).match(/phase10_ui.cjs:\d+/)?.[0]);
    if (page()) {
      const words = ['Campus feed', 'Campus field journal exhibition', 'Feed unavailable', 'No posts yet', 'Campus overview', 'Light on the library steps', 'Courtyard in two frames', 'Academic filters', 'Search campus', 'Choose a community', 'No matching results', 'Log in', 'Account access unavailable', 'Cannot verify access', 'Search is unavailable', 'Loading campus feed', 'New post', 'Refresh feed', 'Photo viewer', 'Private Campus'];
      console.log('Visible labels', await page().evaluate(ws => ws.filter(w => [...document.querySelectorAll('flt-semantics')].some(el => [el.textContent, el.getAttribute('aria-label')].some(v => v?.includes(w)))), words).catch(() => []));
      await page().screenshot({
        path: '/tmp/camp10/diagnostic-' + mode + '.png'
      }).catch(() => {});
    }
    throw e;
  }
};
