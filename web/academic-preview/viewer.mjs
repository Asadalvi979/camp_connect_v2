// Mozilla PDF.js 5.6.205, distributed locally under the adjacent Apache license.
import {getDocument,GlobalWorkerOptions,PDFDataRangeTransport} from './pdf.min.mjs';
GlobalWorkerOptions.workerSrc = new URL('./pdf.worker.min.mjs', import.meta.url).href;
const get = id => document.getElementById(id);
let port, size, doc, loading, task, number=1, zoom=1, rendering=0, sequence=0, generation=0;
const requests = new Map();
const messages = {
  unavailable: 'Connection interrupted. Retry preview or return to the resource to download.',
  denied: 'Access to this document is no longer available.',
  replaced: 'This PDF version is unavailable. Reopen the resource to check access or find a replacement.',
  unsupported: 'This PDF cannot be previewed. Return to the resource for an authorized download.',
};
function clearPage() {
  get('page').width=0;
  get('page').height=0;
  get('words').textContent='';
}
function stop(reason) {
  generation++;
  rendering++;
  task?.cancel(); task=null;
  port?.postMessage({cancel:true});
  for (const {reject} of requests.values()) reject(new Error('cancelled'));
  requests.clear();
  if (loading) loading.destroy().catch(()=>{});
  loading=null; doc=null;
  clearPage();
  for(const id of ['prev','next','larger','smaller']) get(id).disabled=true;
  get('status').textContent=messages[reason] ?? 'Loading document…';
  get('retry').hidden=reason!=='unavailable';
}
function read(start,end) {
  const id=++sequence;
  return new Promise((resolve,reject)=>{
    requests.set(id,{resolve,reject});
    port.postMessage({id,start,end});
  });
}
async function render(checkAccess=true) {
  if(!doc) return;
  const request=++rendering;
  const active=generation;
  task?.cancel();
  get('status').textContent='Loading page '+number+'…';
  try {
    // PDF.js may already hold the next page. Check current entitlement on navigation too.
    if(checkAccess) await read(0,Math.min(size,16));
    if(request!==rendering) return;
    const page=await doc.getPage(number);
    if(request!==rendering) return;
    const initial=page.getViewport({scale:1});
    const scale=Math.min(2,Math.max(220,document.body.clientWidth-24)/initial.width)*zoom;
    const view=page.getViewport({scale:Math.min(scale,2400/Math.max(initial.width,initial.height))});
    const canvas=get('page');
    canvas.width=Math.ceil(view.width);canvas.height=Math.ceil(view.height);
    task=page.render({canvas,viewport:view});
    await task.promise;
    const words=await page.getTextContent();
    if(request!==rendering) return;
    get('words').textContent=words.items.map(item=>item.str||'').join(' ');
    get('status').textContent='Page '+number+' of '+doc.numPages;
    for(const [id,disabled] of [['prev',number<=1],['next',number>=doc.numPages],['larger',zoom>=2],['smaller',zoom<=.75]])get(id).disabled=disabled;
  } catch(error) {
    if(active===generation && request===rendering) stop(messages[error.message]?error.message:'unsupported');
  }
}
async function open() {
  stop();
  number=1;zoom=1;
  const active=generation;
  try {
    const initial=await read(0,Math.min(16,size));
    if(active!==generation) return;
    const ranges=new PDFDataRangeTransport(size,initial);
    ranges.requestDataRange=async(start,end)=>{
      try {
        const chunk=await read(start,end);
        if(active===generation) ranges.onDataRange(start,chunk);
      }catch(e){if(active===generation) stop(e.message);}
    };
    loading=getDocument({range:ranges,rangeChunkSize:65536,disableStream:true,disableAutoFetch:true,
      isEvalSupported:false,useWasm:false,useSystemFonts:true,disableFontFace:true,enableXfa:false,
      maxImageSize:8000000,stopAtErrors:true});
    const loaded=await loading.promise;
    if(active!==generation) return;
    doc=loaded;
    await render(false);
  }catch(error){if(active===generation)stop(messages[error.message]?error.message:'unsupported');}
}
get('prev').onclick=()=>{if(number>1){number--;render();}};
get('next').onclick=()=>{if(doc && number<doc.numPages){number++;render();}};
get('larger').onclick=()=>{zoom=Math.min(2,zoom+.25);render();};
get('smaller').onclick=()=>{zoom=Math.max(.75,zoom-.25);render();};
get('retry').onclick=open;
window.addEventListener('message',event=>{
  if(port || event.source!==parent || event.origin!==location.origin || !event.data?.academicPreview ||
     !Number.isSafeInteger(event.data.size) || event.data.size<=0 || event.data.size>10000000 || event.ports.length!==1)return;
  size=event.data.size;port=event.ports[0];
  port.onmessage=({data})=>{
    if(data.closed){stop('denied');port.close();return;}
    const job=requests.get(data.id);
    if(!job)return;
    requests.delete(data.id);
    if(data.error)job.reject(new Error(data.error));
    else job.resolve(new Uint8Array(data.buffer));
  };
  open();
});
let lastWidth=document.documentElement.clientWidth, pendingResize;
window.addEventListener('resize',()=>{
  const width=document.documentElement.clientWidth;
  if(width===lastWidth)return;
  lastWidth=width;clearTimeout(pendingResize);
  if(doc)pendingResize=setTimeout(()=>render(),100);
});
window.addEventListener('pagehide',()=>{stop();port?.close();});
