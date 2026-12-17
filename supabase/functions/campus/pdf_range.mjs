// RFC 9110 section 14. Ignore unsupported or malformed fields; serve one byte range.
export function pdfRange(header, length) {
  const whole = {status: 200, start: 0, end: length - 1};
  if (!header || header.length > 512) return whole;
  const match = /^bytes=(\d*)-(\d*)$/i.exec(header.trim());
  if (!match || (!match[1] && !match[2])) return whole;
  const size = BigInt(length);
  if (!match[1]) {
    const tail = BigInt(match[2]);
    if (!tail || !size) return {status: 416};
    return {status: 206, start: Number(tail >= size ? 0n : size - tail), end: length - 1};
  }
  const first = BigInt(match[1]);
  const last = match[2] ? BigInt(match[2]) : null;
  if (last !== null && last < first) return whole;
  if (first >= size) return {status: 416};
  return {status: 206, start: Number(first), end: last === null || last >= size ? length - 1 : Number(last)};
}

// The immutable version carries a whole-object SHA-256. Hash the upstream stream
// before releasing any bytes, retaining only the requested interval in memory.
export async function verifiedInterval(response, size, digest, start, end, hash) {
  if (response.status !== 200 || !response.body || response.headers.has('content-range')) {
    await response.body?.cancel();
    throw new Error('Incomplete upstream representation');
  }
  const reader = response.body.getReader();
  const bytes = new Uint8Array(end - start + 1);
  let offset = 0;
  try {
    while (true) {
      const {value, done} = await reader.read();
      if (done) break;
      const next = offset + value.length;
      if (next > size) throw new Error('Unexpected upstream length');
      hash.update(value);
      const from = Math.max(offset, start), to = Math.min(next, end + 1);
      if (from < to) bytes.set(value.subarray(from - offset, to - offset), from - start);
      offset = next;
    }
  } finally {
    await reader.cancel();
  }
  if (offset !== size || hash.digest('hex') !== digest) throw new Error('Unverified upstream representation');
  return bytes;
}
