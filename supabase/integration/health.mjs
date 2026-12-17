import postgres from 'postgres';
import { localTarget } from './local-target.mjs';

const cfg = await localTarget();
const sql = postgres(cfg.DB_URL, { max: 1, prepare: false, connect_timeout: 10 });
async function probe(label, run) {
  try {
    const result = await run();
    console.log('PASSED', label, result);
  } catch (err) {
    console.log('FAILED', label, err.name, /^HTTP \d+$/.test(err.message) ? err.message : '');
    process.exitCode = 1;
  }
}
async function http(base, path, accepted) {
  const origin = new URL(base);
  if (origin.protocol !== 'http:' || !['127.0.0.1','localhost','[::1]'].includes(origin.hostname)) {
    throw Error('Nonlocal endpoint');
  }
  const response = await fetch(new URL(path, origin), { redirect: 'manual',
    headers: { apikey: cfg.PUBLISHABLE_KEY }, signal: AbortSignal.timeout(base === cfg.STUDIO_URL ? 360000 : 120000) });
  if (!accepted.includes(response.status)) throw Error('HTTP '+response.status);
  return response.status;
}
await probe('PostgreSQL', async () => (await sql`show server_version`)[0].server_version);
await sql.end();
await probe('Auth', () => http(cfg.API_URL, '/auth/v1/health', [200]));
await probe('PostgREST', () => http(cfg.API_URL, '/rest/v1/', [200]));
await probe('Mailpit', () => http(cfg.MAILPIT_URL, '/api/v1/messages?limit=1', [200]));
await probe('Storage', () => http(cfg.API_URL, '/storage/v1/status', [200]));
if (!process.argv.includes('--health-review')) {
  await probe('Studio', () => http(cfg.STUDIO_URL, '/', [200,302,307,308]));
}
await probe('campus Edge handler', () => http(cfg.API_URL, '/functions/v1/campus', [405]));
await probe('Realtime socket', async () => {
  const url = new URL('/realtime/v1/websocket', cfg.API_URL);
  url.protocol='ws:'; url.searchParams.set('apikey',cfg.PUBLISHABLE_KEY); url.searchParams.set('vsn','1.0.0');
  return new Promise((resolve,reject) => {
    const socket = new WebSocket(url);
    const timer=setTimeout(()=>{socket.close();reject(Error('Timeout'));},30000);
    socket.onopen=()=>{clearTimeout(timer);socket.close();resolve('connected');};
    socket.onerror=()=>{clearTimeout(timer);reject(Error('WebSocket'));};
  });
});
