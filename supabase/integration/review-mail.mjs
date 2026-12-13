// Local Mailpit transport only. Never accept an arbitrary recipient or origin.
import assert from 'node:assert/strict';
import postgres from 'postgres';
import { localTarget } from './local-target.mjs';

const cfg = await localTarget(),
  sql = postgres(cfg.DB_URL, { max: 1, prepare: false, onnotice() {} });
let count = 0;
try {
  for (let i = 0; i < 100; i++) {
    const delivered = await sql.begin(async (tx) => {
      const [row] =
        await tx`select event_id,recipient from campus_private.review_mail where delivered_at is null order by event_id limit 1 for update skip locked`;
      if (!row) return false;
      const result = await fetch(new URL('/api/v1/send', cfg.MAILPIT_URL), {
        method: 'POST',
        redirect: 'error',
        signal: AbortSignal.timeout(5000),
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({
          From: { Email: 'accounts@campconnect.invalid', Name: 'CampConnect' },
          To: [{ Email: row.recipient }],
          Subject: 'Your CampConnect application has an update',
          Text: 'Sign in to CampConnect to view your application status and any requested information.',
        }),
      });
      assert.ok(result.ok, 'Mailpit HTTP ' + result.status);
      await tx`update campus_private.review_mail set delivered_at=now() where event_id=${row.event_id}`;
      return true;
    });
    if (!delivered) break;
    count++;
  }
  const url = new URL('/api/v1/search', cfg.MAILPIT_URL);
  url.searchParams.set('query', 'subject:"Your CampConnect application has an update"');
  const r = await fetch(url, { redirect: 'error' });
  assert.ok(r.ok);
  assert.ok((await r.json()).messages.length > 0);
  console.log('PASSED private review notification captured in Mailpit;', count, 'delivered on this run');
} catch (e) {
  console.error('FAILED local notification capture', e.name);
  process.exitCode = 1;
} finally {
  await sql.end();
}
