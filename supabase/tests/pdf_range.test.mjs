import test from 'node:test';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {pdfRange, verifiedInterval} from '../functions/campus/pdf_range.mjs';

test('single PDF ranges, invalid inputs, clipping and large decimals', () => {
  const whole = {status: 200, start: 0, end: 8191};
  for (const field of [null, 'pages=0-3', 'bytes=-', 'bytes=7-3', 'bytes=2.2-4',
    'bytes=0-2,5-6', 'bytes=' + '0'.repeat(513) + '-1']) assert.deepEqual(pdfRange(field,8192),whole);
  for (const [value,start,end] of [['0-15',0,15],['100-199',100,199],['0-0',0,0],
    ['8000-',8000,8191],['-64',8128,8191],['8100-999999999999999999999999',8100,8191],
    ['-999999999999999999999',0,8191]]) assert.deepEqual(pdfRange('bytes='+value,8192),{status:206,start,end});
  for (const value of ['8192-9000','-0','999999999999999999999999-']) assert.deepEqual(pdfRange('bytes='+value,8192),{status:416});
});
test('verified slice checks bytes outside the interval, upstream status and full size', async () => {
  const data=Buffer.from('abcdefghij');
  const hash=()=>createHash('sha256'), digest=hash().update(data).digest('hex');
  const read=r=>verifiedInterval(r,10,digest,2,5,hash());
  const stream=new ReadableStream({start(c){c.enqueue(data.subarray(0,4));c.enqueue(data.subarray(4));c.close();}});
  assert.deepEqual(Buffer.from(await read(new Response(stream))),Buffer.from('cdef'));
  for(const r of [new Response('abcdefghik'),new Response('abcdefghijx'),new Response('abcdefghi'),
    new Response(data,{status:206}),new Response(data,{headers:{'content-range':'bytes 0-9/10'}})]) await assert.rejects(read(r));
});
