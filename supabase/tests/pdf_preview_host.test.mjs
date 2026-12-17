import test from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {attachAcademicPreview} from '../../web/academic-preview/host.mjs';

test('closing the PDF frame or switching accounts fences an in-flight browser response', async t => {
  const globals=['location','document','fetch'];
  const original=globals.map(k=>Object.getOwnPropertyDescriptor(globalThis,k));
  t.after(()=>globals.forEach((k,i)=>original[i]?Object.defineProperty(globalThis,k,original[i]):delete globalThis[k]));
  globalThis.location=new URL('http://localhost/');
  globalThis.document={baseURI:location.href};
  for(const kind of ['close','switch']){
    let port, token='synthetic', signal;
    const started=Promise.withResolvers(), deferred=Promise.withResolvers();
    globalThis.fetch=async(_url,options)=>{signal=options.signal;started.resolve();return deferred.promise;};
    const frame=new EventTarget();
    frame.contentWindow={postMessage(_msg,_origin,ports){[port]=ports;}};
    const close=attachAcademicPreview(frame,'http://localhost/academic-preview','test',8192,'test-digest',()=>token);
    frame.dispatchEvent(new Event('load'));
    const answer=once(port,'message');
    port.postMessage({id:1,start:0,end:16});
    await started.promise;
    if(kind==='close') close(); else token=null;
    deferred.resolve(new Response(new Uint8Array(16),{status:206}));
    assert.deepEqual((await answer)[0],{closed:true});
    assert.equal(signal.aborted,true);
    close();port.close();
  }
});
