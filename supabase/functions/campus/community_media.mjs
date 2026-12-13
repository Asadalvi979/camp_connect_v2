import {Buffer} from 'node:buffer';
import {createHash} from 'node:crypto';
import {CampusError} from './database.mjs';

function limit(name, fallback) {
  const n=Number(globalThis.Deno?.env.get(name));
  return Number.isSafeInteger(n)&&n>0?Math.min(n,fallback):fallback;
}
export const maxImages=limit('CAMPUS_POST_IMAGE_COUNT',5);
const maxBytes=limit('CAMPUS_POST_IMAGE_BYTES',5*1024*1024);
const maxPixels=limit('CAMPUS_POST_IMAGE_PIXELS',8000000);
const fail=()=>new CampusError('invalid-argument','Choose a supported photo within the image limits.');
const signature=Buffer.from([137,80,78,71,13,10,26,10]);
const crcTable=Array.from({length:256},(_,value)=>{
  for(let bit=0;bit<8;bit++)value=value&1?(value>>>1)^0xedb88320:value>>>1;
  return value>>>0;
});

// New publications accept bounded, non-interlaced 8-bit PNG scanlines. Other
// selected image formats are decoded and normalized by the Flutter picker.
export async function validatePostPng(bytes,path){
  const b=Buffer.from(bytes);
  if(b.length>maxBytes || !b.subarray(0,8).equals(signature) ||
    !path.endsWith('/'+createHash('sha256').update(b).digest('hex')+'.png'))throw fail();
  let w=0,h=0,channels=0,ended=false,offset=8;
  const compressed=[];
  while(offset+12<=b.length){
    const n=b.readUInt32BE(offset),end=offset+8+n;
    if(end+4>b.length)throw fail();
    const type=b.toString('ascii',offset+4,offset+8);
    let crc=-1;
    for(const byte of b.subarray(offset+4,end))crc=crcTable[(crc^byte)&255]^(crc>>>8);
    if(((crc^-1)>>>0)!==b.readUInt32BE(end))throw fail();
    const data=b.subarray(offset+8,end);
    if(type==='IHDR'){
      if(offset!==8||n!==13)throw fail();
      w=data.readUInt32BE(0);h=data.readUInt32BE(4);channels=({0:1,2:3,4:2,6:4})[data[9]];
      if(!w||!h||w*h>maxPixels||!channels||data[8]!==8||data[10]||data[11]||data[12])throw fail();
    }else if(type==='IDAT'&&w)compressed.push(data);
    else if(type==='IEND'&&n===0&&end+4===b.length){ended=true;break;}
    else throw fail();
    offset=end+4;
  }
  if(!ended||!compressed.length)throw fail();
  const stride=w*channels+1, expected=stride*h;
  try{
    const packed=Buffer.concat(compressed);
    const reader=new Blob([packed]).stream().pipeThrough(new DecompressionStream('deflate')).getReader();
    let read=0;
    try{
      for(;;){
        const {value,done}=await reader.read();if(done)break;
        if(read+value.length>expected)throw fail();
        for(let i=(stride-read%stride)%stride;i<value.length;i+=stride)if(value[i]>4)throw fail();
        read+=value.length;
      }
      if(read!==expected)throw fail();
    }finally{await reader.cancel().catch(()=>{});reader.releaseLock();}
  }catch{throw fail();}
}

let readStaged;
export function configureCommunityMedia(reader){readStaged=reader;}
export async function verifyPostImages(paths){
  if(!readStaged&&paths.length)throw new CampusError('failed-precondition','Photo validation is unavailable.');
  for(const path of paths)await validatePostPng(await readStaged(path),path);
}

export async function readStagedPostPhoto(path){
  return readStagedImage(path,'community-post-photos');
}

export async function readStagedImage(path,bucket){
  // Caller already checked current actor, parent, membership, owner, path,
  // metadata and upload age inside the serializable publication transaction.
  const key=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')||JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS')||'{}').default;
  const r=await fetch(Deno.env.get('SUPABASE_URL')+'/storage/v1/object/'+bucket+'/'+path,{
    redirect:'error',headers:{apikey:key,...(key.startsWith('sb_secret_')?{}:{authorization:'Bearer '+key})}});
  if(!r.ok)throw new CampusError('failed-precondition','Photo upload is unavailable.');
  if(Number(r.headers.get('content-length'))>maxBytes || !r.body)throw fail();
  const chunks=[];let size=0;
  for await(const chunk of r.body){size+=chunk.length;if(size>maxBytes)throw fail();chunks.push(chunk);}
  return Buffer.concat(chunks);
}
