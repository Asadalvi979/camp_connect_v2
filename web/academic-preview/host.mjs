// Runs in the Flutter host. The viewer gets a per-frame port bound to exactly one version.
export function attachAcademicPreview(frame, endpoint, key, size, digest, token) {
  const channel = new MessageChannel();
  const active = new Set();
  let closed = false;
  const cancel = () => { for (const controller of active) controller.abort(); };
  function close() {
    if (closed) return;
    closed = true;
    cancel();
    channel.port1.postMessage({closed: true});
    channel.port1.close();
    frame.removeEventListener('load', ready);
  }
  function ready() {
    if (closed) return;
    frame.contentWindow.postMessage({academicPreview: true, size}, location.origin, [channel.port2]);
  }
  channel.port1.onmessage = async ({data}) => {
    if (closed) return;
    if (data.cancel) { cancel(); return; }
    const {id, start, end} = data; // end is exclusive in PDF.js.
    if (![id,start,end].every(Number.isSafeInteger) || start < 0 || end <= start || end > size) return;
    const controller = new AbortController();
    active.add(controller);
    try {
      const bearer = token();
      if (!bearer) { close(); return; }
      const response = await fetch(endpoint, {
        method: 'GET', credentials: 'omit', redirect: 'error', cache: 'no-store', signal: controller.signal,
        headers: {authorization: 'Bearer ' + bearer, apikey: key, Range: 'bytes=' + start + '-' + (end - 1)},
      });
      if (!token()) { close(); return; }
      if (response.status !== 206) {
        await response.body?.cancel();
        const reason = [401,403].includes(response.status) ? 'denied' : response.status === 404 ? 'replaced' : 'unavailable';
        throw new Error(reason);
      }
      if (response.headers.get('content-range') !== 'bytes ' + start + '-' + (end-1) + '/' + size ||
          response.headers.get('etag') !== '"sha256-' + digest + '"' ||
          response.headers.get('content-type') !== 'application/pdf' ||
          Number(response.headers.get('content-length')) !== end - start) {
        await response.body?.cancel();
        throw new Error('replaced');
      }
      const buffer = await response.arrayBuffer();
      if (!token()) { close(); return; }
      if (buffer.byteLength !== end-start) throw new Error('unavailable');
      if (!closed && !controller.signal.aborted) channel.port1.postMessage({id, buffer}, [buffer]);
    } catch (error) {
      if (!closed && !controller.signal.aborted) channel.port1.postMessage({id,
        error: ['denied','replaced'].includes(error.message) ? error.message : 'unavailable'});
    } finally { active.delete(controller); }
  };
  frame.addEventListener('load', ready, {once:true});
  frame.src = new URL('academic-preview/index.html', document.baseURI).href;
  return close;
}
globalThis.attachAcademicPreview = attachAcademicPreview;
