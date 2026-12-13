import { Buffer } from 'node:buffer';
import { deflateSync } from 'node:zlib';
import { CampusError, db } from './database.mjs';
import { syntheticEvidence } from './account_management.mjs';

// Accept only 128 x 128 raw RGBA pixels. The server makes a new PNG, omitting
// source metadata, arbitrary chunks and trailing data from the selected file.
export function avatarPng(content) {
  const side = 128,
    stride = side * 4,
    length = stride * side;
  if (
    typeof content !== 'string' ||
    content.length !== 4 * Math.ceil(length / 3) ||
    !/^[a-zA-Z0-9+/]+={2}$/.test(content)
  )
    throw new CampusError('invalid-argument', 'Invalid portrait pixels.');
  const pixels = Buffer.from(content, 'base64');
  if (pixels.length !== length || pixels.toString('base64') !== content)
    throw new CampusError('invalid-argument', 'Invalid portrait size.');
  function chunk(name, bytes) {
    const result = Buffer.alloc(bytes.length + 12);
    result.writeUInt32BE(bytes.length);
    result.write(name, 4, 4, 'ascii');
    bytes.copy(result, 8);
    let crc = -1;
    for (const byte of result.subarray(4, -4)) {
      crc ^= byte;
      for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ (crc & 1 ? 0xedb88320 : 0);
    }
    result.writeUInt32BE(~crc >>> 0, result.length - 4);
    return result;
  }
  const header = Buffer.alloc(13);
  header.writeUInt32BE(side);
  header.writeUInt32BE(side, 4);
  header[8] = 8;
  header[9] = 6;
  const lines = Buffer.alloc((stride + 1) * side);
  for (let i = 0; i < side; i++) pixels.copy(lines, i * (stride + 1) + 1, i * stride, (i + 1) * stride);
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(lines)),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}
function storage(path, options) {
  const key =
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ||
    JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') || '{}').default;
  if (!key) throw new Error('Storage unavailable');
  return fetch(Deno.env.get('SUPABASE_URL') + '/storage/v1/object/identity-files' + path, {
    ...options,
    headers: {
      apikey: key,
      ...(key.startsWith('sb_secret_') ? {} : { Authorization: 'Bearer ' + key }),
      ...options.headers,
    },
  });
}
export async function writeIdentityFile(path, kind, content) {
  const bytes = kind === 'avatar' ? avatarPng(content) : Buffer.from(syntheticEvidence);
  const result = await storage('/' + path, {
    method: 'POST',
    headers: {
      'Content-Type': kind === 'avatar' ? 'image/png' : 'text/plain',
      'Cache-Control': 'no-store',
    },
    body: bytes,
  });
  if (!result.ok) throw new CampusError('failed-precondition', 'File could not be stored. Try again.');
}
export async function downloadIdentityFile(path) {
  const result = await storage('/' + path, { method: 'GET', headers: {} });
  if (!result.ok) throw new CampusError('not-found', 'The file is unavailable.');
  return Buffer.from(await result.arrayBuffer()).toString('base64');
}
export async function reclaimIdentityFiles() {
  const rows =
    await db.accountQuery(`select o.name from storage.objects o left join campus_private.identity_files f on f.path=o.name
    where o.bucket_id='identity-files' and (f.replaced_at is not null or (f.path is null and o.created_at < now()-interval '1 hour'))
    order by o.created_at limit 50`);
  if (rows.length) {
    const response = await storage('', {
      method: 'DELETE',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ prefixes: rows.map((r) => r.name) }),
    });
    if (!response.ok) throw new Error('Identity file cleanup deferred');
  }
}
