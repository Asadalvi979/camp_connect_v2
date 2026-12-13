// Mozilla PDF.js 5.6.205, distributed locally under the adjacent Apache license.
// Render document pixels and text only. No document actions, forms or external viewer.
import {getDocument,GlobalWorkerOptions} from './pdf.min.mjs';
GlobalWorkerOptions.workerSrc=new URL('./pdf.worker.min.mjs',import.meta.url).href;
const get=id=>document.getElementById(id);
let doc, number=1, zoom=1, task, generation=0;
async function render() {
  const request=++generation;
  task?.cancel();
  try {
    const page=await doc.getPage(number);
    if(request!==generation)return;
    const initial=page.getViewport({scale:1});
    const scale=Math.min(2, (Math.max(220,document.body.clientWidth-24))/initial.width)*zoom;
    const view=page.getViewport({scale:Math.min(scale,2400/Math.max(initial.width,initial.height))});
    const canvas=get('page');
    canvas.width=Math.ceil(view.width);canvas.height=Math.ceil(view.height);
    task=page.render({canvas,viewport:view});
    get('status').textContent='Page '+number+' of '+doc.numPages;
    for(const [id,disabled] of [['prev',number<=1],['next',number>=doc.numPages],['larger',zoom>=2],['smaller',zoom<=.75]])get(id).disabled=disabled;
    get('words').textContent='';
    await task.promise;
    const text=await page.getTextContent();
    if(request===generation)get('words').textContent=text.items.map(item=>item.str||'').join(' ');
  }catch {if(request===generation)get('status').textContent='Preview unavailable. Use the authorized download.';}
}
get('prev').onclick=()=>{number--;render();};get('next').onclick=()=>{number++;render();};
get('larger').onclick=()=>{zoom+=.25;render();};get('smaller').onclick=()=>{zoom-=.25;render();};
window.addEventListener('message',async event=>{
  if(doc || event.source!==parent || event.origin!==location.origin || !(event.data instanceof Uint8Array) || event.data.length>10000000)return;
  try {doc=await getDocument({data:event.data,isEvalSupported:false,useWasm:false,useSystemFonts:true,
    disableFontFace:true,enableXfa:false,maxImageSize:8000000,stopAtErrors:true}).promise;await render();}
  catch {get('status').textContent='Preview unavailable. Use the authorized download.';}
});
