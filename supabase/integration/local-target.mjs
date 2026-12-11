import { readFile, writeFile } from 'node:fs/promises';
import { resolve, basename } from 'node:path';
import { randomBytes } from 'node:crypto';
import { fileURLToPath } from 'node:url';

export async function localTarget() {
  const dir = process.cwd();
  const root = fileURLToPath(new URL('../../.phase03/', import.meta.url));
  const name = basename(dir);
  if (!/^campconnect-p03-[0-9a-f]{16}$/.test(name) || resolve(root, name) !== dir) {
    throw new Error('Run through tools/phase03.py with a generated disposable name.');
  }
  const marker = JSON.parse(await readFile('owner.json', 'utf8'));
  let text = '';
  for await (const chunk of process.stdin) text += chunk;
  const input = JSON.parse(text);
  if (input.name !== name || marker.name !== name || marker.purpose !== 'disposable-synthetic') {
    throw new Error('Disposable stack identity mismatch.');
  }
  const cfg = input.settings;
  for (const key of ['API_URL', 'DB_URL', 'MAILPIT_URL']) {
    const u = new URL(cfg[key]);
    const db = key === 'DB_URL';
    if (!['localhost', '127.0.0.1', '[::1]'].includes(u.hostname) || !u.port ||
        u.search || u.hash || (db ? !['postgresql:', 'postgres:'].includes(u.protocol) ||
        u.pathname !== '/postgres' : u.protocol !== 'http:' || u.username || u.password || u.pathname !== '/')) {
      throw new Error('Unsafe local service configuration.');
    }
  }
  return { ...cfg, fixtureSnapshot: input.snapshot };
}

export async function fixturePassword() {
  const path = 'fixture-password';
  try {
    await writeFile(path, randomBytes(32).toString('base64url'), { flag: 'wx', mode: 0o600 });
  } catch (error) {
    if (error.code !== 'EEXIST') throw error;
  }
  return readFile(path, 'utf8');
}
