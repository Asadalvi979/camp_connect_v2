// Production Flutter client and real protected reads. Only the browser's
// connection to the named loopback stack is fault-injected by this runner.
const assert = require('node:assert/strict');
const http = require('node:http');
const {
  WebSocket,
  WebSocketServer
} = require('ws');
const {
  randomUUID
} = require('node:crypto');
const {
  execFile
} = require('node:child_process');
const {
  promisify
} = require('node:util');
const cli = promisify(execFile);
module.exports = async function ({
  launch,
  shot,
  label,
  input,
  auth,
  password,
  api,
  key,
  stack,
  page
}) {
  const scenario = process.argv[4] ?? 'all';
  assert.ok(['all', 'delivery', 'access', 'reconnect'].includes(scenario));
  const login = email => auth('/auth/v1/token?grant_type=password', {
    email,
    password
  });
  const student = 'p03-student@student.riphahsahiwal.edu.pk';
  const viewer = await login(student),
    author = await login('p03-alumni@campconnect.invalid'),
    admin = await login('p03-admin@campconnect.invalid');
  async function command(actor, action, data) {
    const r = await fetch(new URL('/functions/v1/campus', api), {
      method: 'POST',
      redirect: 'error',
      signal: AbortSignal.timeout(30000),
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
  const suffix = randomUUID().slice(0, 8),
    name = 'Recovery studio ' + suffix;
  const {
    id
  } = await command(admin, 'createCommunity', {
    name,
    operationId: randomUUID(),
    description: 'Local synchronization exercise.',
    categoryId: '08000000-0000-4000-8000-000000000052',
    audience: 'Campus',
    privacy: 'Private',
    rules: 'Synthetic exercise.'
  });
  for (const actor of [viewer, author]) {
    await command(actor, 'setCommunityMembership', {
      communityId: id,
      join: true
    });
    await command(admin, 'decideMembership', {
      communityId: id,
      memberId: actor.user.id,
      revision: 1,
      decision: 'approve',
      reason: 'Local synchronization exercise.'
    });
  }
  const profile = await command(author, 'personalProfile', {});
  async function publish(title) {
    const envelope = {
      kind: 'post',
      owner: author.user.id,
      epoch: profile.identityEpoch,
      operation: randomUUID(),
      payload: {
        communityId: id,
        title,
        content: 'Community workshop update.'
      }
    };
    const receipt = await command(author, 'submitDraft', envelope);
    assert.equal(receipt.confirmed, true);
    assert.deepEqual(await command(author, 'resolveDraft', envelope), receipt);
    return receipt.id;
  }
  async function protectedRows(actor, post) {
    const path = new URL('/rest/v1/campus_records', api);
    path.search = new URLSearchParams({
      select: 'id',
      collection: 'eq.communities/' + id + '/posts',
      id: 'eq.' + post
    });
    const r = await fetch(path, {
      headers: {
        apikey: key,
        authorization: 'Bearer ' + actor.access_token
      },
      signal: AbortSignal.timeout(15000)
    });
    assert.equal(r.status, 200);
    return r.json();
  }
  let reads = 0,
    hold,
    changedFrames = 0;
  const wire = {
    accepted: 0,
    refused: 0,
    closed: 0,
    binary: 0,
    personalBroadcast: 0,
    otherBroadcast: 0
  };
  function holdNextRead() {
    let ids,
      delivered = false,
      release;
    const gate = new Promise(resolve => release = resolve);
    hold = {
      captured: rows => {
        ids = rows.map(row => row.id);
      },
      fulfilled: () => {
        delivered = true;
      },
      gate
    };
    return {
      wait: async () => {
        await observe(() => ids !== undefined, 'in-flight protected response');
        return ids;
      },
      release,
      finished: () => observe(() => delivered, 'delayed protected response released')
    };
  }
  let mode = 'normal',
    live,
    dropped = 0,
    duplicate = 0,
    realAcks = 0;
  async function intercept(p) {
    await p.route('**/rest/v1/campus_records?*', async route => {
      const u = new URL(route.request().url());
      if (u.searchParams.get('collection') !== 'eq.communities/' + id + '/posts' || route.request().method() !== 'GET') return route.fallback();
      reads++;
      const pending = hold;
      if (!pending) return route.fallback();
      hold = null;
      const response = await route.fetch();
      assert.equal(response.status(), 200);
      pending.captured(await response.json());
      await pending.gate;
      await route.fulfill({
        response
      });
      pending.fulfilled();
    });
    // Use a native Chromium WebSocket, including actual failed upgrade
    // responses during the outage. All upstream traffic stays on the named API.
    const ticket = '/' + randomUUID();
    const server = http.createServer((_, res) => {
      res.writeHead(404);
      res.end();
    });
    const sockets = new WebSocketServer({
      noServer: true
    });
    server.on('upgrade', (req, network, head) => {
      const incoming = new URL(req.url, 'http://127.0.0.1');
      if (incoming.pathname !== ticket || mode === 'disconnected') {
        wire.refused++;
        network.end('HTTP/1.1 503 Service Unavailable\r\nConnection: close\r\nContent-Length: 0\r\n\r\n');
        return;
      }
      const target = new URL('/realtime/v1/websocket', api);
      target.protocol = 'ws:';
      target.search = incoming.search;
      const upstream = new WebSocket(target);
      upstream.on('error', () => network.destroy());
      network.on('error', () => upstream.terminate());
      upstream.once('open', () => sockets.handleUpgrade(req, network, head, client => {
        live = client;
        wire.accepted++;
        client.on('message', (bytes, binary) => {
          if (upstream.readyState === WebSocket.OPEN) upstream.send(bytes, {
            binary
          });
        });
        client.on('error', () => upstream.terminate());
        client.on('close', () => {
          wire.closed++;
          upstream.terminate();
        });
        upstream.on('close', () => client.terminate());
        upstream.on('message', (bytes, binary) => {
          if (client.readyState !== WebSocket.OPEN) return;
          let message;
          if (!binary) {
            try {
              message = JSON.parse(bytes.toString('utf8'));
            } catch {}
          } else {
            wire.binary++;
            if (bytes.length >= 5 && bytes[0] === 4) {
              const topicEnd = 5 + bytes[1],
                eventEnd = topicEnd + bytes[2];
              if (eventEnd <= bytes.length) message = {
                topic: bytes.toString('utf8', 5, topicEnd),
                event: 'broadcast',
                payload: {
                  event: bytes.toString('utf8', topicEnd, eventEnd)
                }
              };
            }
          }
          const [topic, event, payload] = Array.isArray(message) ? message.slice(2) : [message?.topic, message?.event, message?.payload];
          const personal = topic === 'realtime:campus-user-' + viewer.user.id;
          if (personal && event === 'phx_reply' && payload?.status === 'ok') realAcks++;
          if (event === 'broadcast') wire[personal ? 'personalBroadcast' : 'otherBroadcast']++;
          const changed = personal && event === 'broadcast' && payload?.event === 'changed';
          if (changed) changedFrames++;
          if (changed && mode === 'drop') {
            dropped++;
            return;
          }
          client.send(bytes, {
            binary
          });
          if (changed && mode === 'duplicate') {
            duplicate++;
            client.send(bytes, {
              binary
            });
          }
        });
      }));
    });
    await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
    server.unref();
    p.on('close', () => {
      for (const c of sockets.clients) c.terminate();
      sockets.close();
      server.close();
    });
    await p.addInitScript(({
      apiOrigin,
      relay
    }) => {
      const Native = window.WebSocket;
      window.WebSocket = class extends Native {
        constructor(url, ...args) {
          const u = new URL(url);
          super(u.host === apiOrigin && u.pathname === '/realtime/v1/websocket' ? relay + u.search : url, ...args);
        }
      };
    }, {
      apiOrigin: api.host,
      relay: 'ws://127.0.0.1:' + server.address().port + ticket
    });
  }
  const observe = async (fn, description, ms = 20000) => {
    const end = Date.now() + ms;
    while (!fn() && Date.now() < end) await new Promise(r => setTimeout(r, 80));
    if (!fn()) console.error('Observation unavailable', description, JSON.stringify(wire), 'reads', reads);
    assert.ok(fn(), description);
  };
  console.log('Ready: approved synthetic fixture');
  await launch(student, false, intercept);
  const p = page();
  p.on('pageerror', error => console.log('Browser error class', error.name));
  p.on('requestfailed', r => {
    const path = new URL(r.url()).pathname;
    if (['/rest/v1/campus_records', '/functions/v1/campus'].includes(path)) console.log('Protected request interrupted', path);
  });
  const button = s => p.getByRole('button', {
    name: s,
    exact: true
  }).or(label(s)).first();
  const visible = s => p.getByText(s, {
    exact: false
  }).or(p.getByLabel(s, {
    exact: false
  })).first();
  console.log('Ready: production session');
  await button('Communities').click();
  await input('Search my groups', name);
  await button('Open discussion').click();
  const refresh = button('Refresh discussion');
  await refresh.waitFor({
    state: 'attached'
  });
  // The tooltip text can occupy a zero-size child in Flutter's semantics
  // tree after a viewport change. Activate its owning accessible control.
  async function refreshDiscussion() {
    await refresh.evaluate(element => {
      const control = element.closest('[role="button"],button');
      if (!control) throw new Error('Refresh semantics control unavailable');
      control.click();
    });
  }
  await observe(() => realAcks > 0, 'personal channel joined');
  console.log('Ready: production discussion and personal channel');
  async function row(title) {
    const match = p.getByText(title, {
      exact: true
    }).or(p.getByLabel(title, {
      exact: true
    }));
    await match.first().waitFor({
      state: 'attached',
      timeout: 20000
    });
    assert.equal(await match.count(), 1);
    return match.first();
  }
  const normal = 'Open studio session';
  const signals = changedFrames;
  await publish(normal);
  await observe(() => changedFrames > signals, 'normal personal broadcast');
  await row(normal);
  console.log('PASSED normal broadcast and authorized read');
  const whileDown = 'Campus studio hours';
  if (scenario !== 'access') {
    if (scenario === 'all' || scenario === 'delivery') {
      mode = 'drop';
      const missed = 'Field notes from the workshop';
      await publish(missed);
      await observe(() => dropped > 0, 'real changed frame deliberately dropped');
      await refreshDiscussion();
      await shot('missed-event-recovered', await row(missed));
      console.log('PASSED dropped real broadcast; manual protected read recovered the committed post');
      mode = 'duplicate';
      const next = 'Student workshop schedule';
      await publish(next);
      await observe(() => duplicate > 0, 'real changed frame duplicated');
      await shot('duplicate-event-single-post', await row(next));
      console.log('PASSED duplicate real broadcast rendered one post');
      const held = holdNextRead();
      await refreshDiscussion();
      await held.wait();
      const later = 'Summer workshop dates';
      const observed = changedFrames;
      await publish(later);
      await observe(() => changedFrames > observed, 'change while protected read was in flight');
      held.release();
      await row(later);
      console.log('PASSED slow in-flight snapshot followed by latest authorized data');
      mode = 'disconnected';
      live.close(1012, 'Local recovery check');
      const reconnecting = visible('Live updates are reconnecting. You can still refresh this discussion.');
      await shot('temporarily-disconnected', reconnecting);
      const offline = 'Updated room assignment';
      await publish(offline);
      console.log('Ready: offline publication confirmed, refresh controls', await refresh.count());
      await refreshDiscussion();
      console.log('Ready: manual refresh requested', JSON.stringify(wire), 'reads', reads);
      await row(offline);
      await shot('manual-refresh-offline', await row(offline));
      console.log('PASSED manual refresh while WebSocket unavailable');
      const automatic = 'Morning workshop hours';
      const previousReads = reads;
      const started = Date.now();
      await publish(automatic);
      await observe(() => reads > previousReads, 'automatic foreground refresh', 75000);
      await row(automatic);
      await shot('automatic-foreground-recovery', await row(automatic));
      console.log('PASSED automatic foreground reconciliation without manual refresh after', Date.now() - started, 'ms');

      // Send the browser visibility event that Flutter Web uses for its lifecycle.
      // HTTP and WebSocket transport remain real. Count only this discussion query.
      await p.evaluate(() => {
        Object.defineProperty(document, 'visibilityState', {
          configurable: true,
          get: () => 'hidden'
        });
        Object.defineProperty(document, 'hidden', {
          configurable: true,
          get: () => true
        });
        document.dispatchEvent(new Event('visibilitychange'));
      });
      const resumed = 'Afternoon workshop hours';
      await publish(resumed);
      const hiddenReads = reads;
      await p.waitForTimeout(65000);
      assert.equal(reads, hiddenReads, 'no periodic protected discussion read while hidden');
      await p.evaluate(() => {
        delete document.visibilityState;
        delete document.hidden;
        document.dispatchEvent(new Event('visibilitychange'));
        window.dispatchEvent(new Event('focus'));
      });
      await row(resumed);
      console.log('PASSED background refresh paused and resume reconciled');
      if (scenario === 'delivery') return;
    } else {
      mode = 'disconnected';
      live.close(1012, 'Local recovery check');
      await visible('Live updates are reconnecting. You can still refresh this discussion.').waitFor({
        state: 'attached'
      });
    }
    // Restart only the named synthetic stack. The same browser and user session
    // stay alive across this real service lifecycle transition.
    console.log('Ready: stopping named stack with browser open', JSON.stringify(wire));
    await cli('python3', ['tools/phase03.py', 'stop', stack], {
      timeout: 120000
    });
    await cli('python3', ['tools/phase03.py', 'start', stack], {
      timeout: 120000
    });
    console.log('Ready: named service restarted', JSON.stringify(wire));
    await publish(whileDown);
    const before = realAcks;
    mode = 'normal';
    await observe(() => realAcks > before, 'personal channel rejoined after restart', 75000);
    await shot('reconnected-after-restart', await row(whileDown));
    console.log('PASSED original browser session reconciled after named service restart');
  }
  if (scenario === 'reconnect') return;
  mode = 'drop';
  const protectedTitle = 'Private review appointment';
  const protectedId = await publish(protectedTitle);
  const old = holdNextRead();
  await refreshDiscussion();
  assert.ok((await old.wait()).includes(protectedId));
  mode = 'normal';
  const membership = (await command(admin, 'communityGovernance', {})).memberships.find(m => m.memberId === viewer.user.id && m.communityId === id);
  await command(admin, 'decideMembership', {
    communityId: id,
    memberId: viewer.user.id,
    revision: membership.revision,
    decision: 'remove',
    reason: 'Local access review.'
  });
  await shot('revoked-open-discussion', visible('Discussion unavailable'));
  assert.deepEqual(await protectedRows(viewer, protectedId), []);
  // Revocation invalidated the held response. Observe the queued replacement
  // and its actual RLS-filtered result before releasing it to Flutter.
  const denied = holdNextRead();
  old.release();
  await old.finished();
  assert.deepEqual(await denied.wait(), []);
  denied.release();
  await denied.finished();
  await visible('Discussion unavailable').waitFor({
    state: 'attached'
  });
  assert.equal(await p.getByText(protectedTitle, {
    exact: true
  }).count(), 0);
  assert.equal(await p.getByText(normal, {
    exact: true
  }).count(), 0);
  console.log('PASSED membership removal cleared the open discussion and denied protected REST, including a delayed snapshot');
  const outsider = 'p03-outsider@student.riphahsahiwal.edu.pk';
  await p.getByRole('button', {
    name: /^Back$/i
  }).first().click();
  await button('Settings').click();
  await visible('Account security').waitFor({
    state: 'attached'
  });
  await p.mouse.move(800, 780);
  await p.mouse.wheel(0, 2000);
  await button('Log out').click();
  console.log('Ready: signed out through account settings');
  // Commit the focused Flutter editor before activating the semantic submit
  // control. Confirm the real Auth response without recording form values.
  const signIn = p.getByRole('button', {name: 'Log in', exact: true});
  await input('Email address', outsider);
  await input('Password', password);
  await p.keyboard.press('Tab');
  const [loginResponse] = await Promise.all([
    p.waitForResponse(response => {
      const url = new URL(response.url());
      return url.origin === api.origin && url.pathname === '/auth/v1/token' &&
        url.searchParams.get('grant_type') === 'password' && response.request().method() === 'POST';
    }, {timeout: 20000}),
    signIn.evaluate(control => control.click())
  ]);
  const submitted = loginResponse.request().postDataJSON();
  assert.ok(submitted.email === outsider, 'Expected synthetic account in sign-in request');
  assert.ok(submitted.password === password, 'Expected completed password field');
  assert.equal(loginResponse.status(), 200);
  console.log('Ready: second account authenticated through the browser');
  await button('Communities').click();
  await button('Discover').click();
  await input('Search all groups', name);
  await button('Preview').click();
  await shot('switched-account-denied', visible('Discussion unavailable'));
  assert.deepEqual(await protectedRows(await login(outsider), protectedId), []);
  assert.equal(await p.getByText(protectedTitle, {
    exact: true
  }).count(), 0);
  console.log('PASSED second account could discover the group but could not recover its private post');
};
