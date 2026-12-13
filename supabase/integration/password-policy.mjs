import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { localTarget, fixturePassword } from './local-target.mjs';
import { otpFor } from './transport.mjs';
const cfg = await localTarget(),
  password = await fixturePassword(),
  pause = (ms) => new Promise((r) => setTimeout(r, ms));
const email = 'p07-recovery-' + randomUUID() + '@example.test';
const api = (path, body, token, method = 'POST') =>
  fetch(new URL('/auth/v1/' + path, cfg.API_URL), {
    method,
    redirect: 'error',
    signal: AbortSignal.timeout(15000),
    headers: {
      apikey: cfg.PUBLISHABLE_KEY,
      'content-type': 'application/json',
      ...(token ? { authorization: 'Bearer ' + token } : {}),
    },
    body: JSON.stringify(body),
  });
const verify = (type, token) => api('verify', { type, email, token });
async function ok(p) {
  const r = await p;
  assert.ok(r.ok, 'HTTP ' + r.status);
  return r.json();
}
const no = async (p) => {
  const r = await p;
  assert.ok(r.status >= 400 && r.status < 500, 'expected a client error, got ' + r.status);
};
let stage = 'signup resend and replacement';
try {
  const since = Date.now(),
    seen = new Set();
  await ok(api('signup', { email, password }));
  const first = await otpFor(cfg, email, since, seen);
  await no(api('resend', { type: 'signup', email }));
  await pause(61500);
  const resent = Date.now();
  await ok(api('resend', { type: 'signup', email }));
  const second = await otpFor(cfg, email, resent, seen);
  assert.notEqual(first, second);
  await no(verify('signup', first));
  const session = await ok(verify('signup', second));
  console.log('PASSED replacement signup challenge and stale-code denial');
  stage = 'authenticated password change';
  const next = password + '-changed';
  // Reauthenticate with Auth before changing the password, including on servers
  // which treat the optional current_password attribute as advisory.
  await no(api('token?grant_type=password', { email, password: 'invalid-development-input' }));
  const fresh = await ok(api('token?grant_type=password', { email, password }));
  assert.equal(fresh.user.id, session.user.id);
  await ok(api('user', { password: next, current_password: password }, fresh.access_token, 'PUT'));
  await no(api('token?grant_type=password', { email, password }));
  await ok(api('token?grant_type=password', { email, password: next }));
  console.log('PASSED authenticated password replacement and old credential denial');
  stage = 'recovery expiry and replay';
  const now = Date.now();
  await ok(api('recover', { email }));
  const expired = await otpFor(cfg, email, now, seen);
  await pause(302000);
  await no(verify('recovery', expired));
  const freshAt = Date.now();
  await ok(api('recover', { email }));
  const valid = await otpFor(cfg, email, freshAt, seen);
  const recovery = await ok(verify('recovery', valid));
  assert.equal(recovery.user.id, session.user.id);
  await no(verify('recovery', valid));
  await ok(api('user', { password: password + '-recovered' }, recovery.access_token, 'PUT'));
  await no(api('token?grant_type=password', { email, password: next }));
  console.log('PASSED expired and replayed recovery challenge denial and same-UID password reset');
} catch (e) {
  console.error('FAILED', stage, e.name);
  process.exitCode = 1;
}
