import {Buffer} from 'node:buffer';
import {createHash} from 'node:crypto';
import {inflateRawSync,inflateSync} from 'node:zlib';
import {CampusError} from './database.mjs';

export const academicLimit = 10000000;
const office = 'application/vnd.openxmlformats-officedocument.';
export const academicMime = Object.freeze({
  pdf:'application/pdf', docx:office+'wordprocessingml.document',
  pptx:office+'presentationml.presentation', xlsx:office+'spreadsheetml.sheet',
});
const parts = {
  docx:['word/document.xml','document','wordprocessingml'],
  pptx:['ppt/presentation.xml','presentation','presentationml'],
  xlsx:['xl/workbook.xml','workbook','spreadsheetml'],
};
const maxExpanded = 32_000_000, maxEntry = 12_000_000;
function check(value) { if (!value) throw new CampusError('invalid-argument','The document structure or file limits could not be verified.'); }
const checksumTable = Array.from({length:256},(_,n)=>{
  for(let i=0;i<8;i++) n=(n>>>1)^((n&1)?0xedb88320:0);
  return n>>>0;
});
function crc(bytes) {
  let n=-1;
  for(const byte of bytes) n=(n>>>8)^checksumTable[(n^byte)&255];
  return (~n)>>>0;
}
function xml(bytes, Parser, visit) {
  const parser = new Parser({xmlns:true});
  let depth=0, elements=0;
  parser.on('doctype',()=>check(false));
  parser.on('opentag',tag=>{
    check(++depth<=100 && ++elements<=200000);
    visit(tag,depth);
  });
  parser.on('closetag',()=>depth--);
  parser.write(new TextDecoder('utf-8',{fatal:true}).decode(bytes)).close();
  check(depth===0 && elements>0);
}
function validateOffice(b,format,Parser) {
  // Central directory sizes are budgets, never authority for expanded output.
  check(b.length>=22 && b.readUInt32LE(0)===0x04034b50);
  const end=b.lastIndexOf(Buffer.from([80,75,5,6]));
  check(end>=0 && end+22<=b.length && end+22+b.readUInt16LE(end+20)===b.length);
  const count=b.readUInt16LE(end+10), start=b.readUInt32LE(end+16);
  check(b.readUInt32LE(end+4)===0 && b.readUInt16LE(end+8)===count && count>0 && count<=1024 &&
    start+b.readUInt32LE(end+12)===end);
  const [main,root,family]=parts[format], names=new Set(), ranges=[];
  let offset=start,total=0,hasMain=false,hasType=false,hasRelation=false,printerData=false,printerType=false;
  for(let i=0;i<count;i++) {
    check(offset+46<=end && b.readUInt32LE(offset)===0x02014b50);
    const flags=b.readUInt16LE(offset+8), method=b.readUInt16LE(offset+10), crc32=b.readUInt32LE(offset+16),
      compressed=b.readUInt32LE(offset+20), size=b.readUInt32LE(offset+24), n=b.readUInt16LE(offset+28),
      local=b.readUInt32LE(offset+42);
    check((flags & ~0x80e)===0 && [0,8].includes(method) && size<=maxEntry && (total+=size)<=maxExpanded);
    check(offset+46+n<=end && n>0 && n<=512);
    const rawName=b.subarray(offset+46,offset+46+n), name=new TextDecoder('utf-8',{fatal:true}).decode(rawName);
    const safePath=name.replace(/\/$/,'');
    check(!names.has(name.toLowerCase()) && !/[\\:%\x00-\x1f]/.test(name) &&
      safePath.split('/').every(p=>p && p!=='.' && p!=='..'));
    names.add(name.toLowerCase());
    const printer=format==='pptx' && /^ppt\/printerSettings\/printerSettings[0-9]+\.bin$/.test(name);
    if(printer) {check(size>0 && size<=65536);printerData=true;}
    check((printer || !/\.bin$/i.test(name)) && !/\.(?:exe|dll|vbs|js|cmd|com|bat|msi|html?|docm|xlsm|pptm)$/i.test(name) &&
      !/(?:^|\/)(?:embeddings|activeX)(?:\/|$)/i.test(name));
    check(local+30+n<=start && b.readUInt32LE(local)===0x04034b50 && b.readUInt16LE(local+6)===flags &&
      b.readUInt16LE(local+8)===method && b.readUInt16LE(local+26)===n && rawName.equals(b.subarray(local+30,local+30+n)));
    const data=local+30+n+b.readUInt16LE(local+28);
    check(data+compressed<=start);
    ranges.push([local,data+compressed]);
    const input=b.subarray(data,data+compressed);
    const out=method===0?input:inflateRawSync(input,{maxOutputLength:Math.max(1,size)});
    check(out.length===size && crc(out)===crc32);
    if(printer) check(out.length>=12 && out.readUInt32LE(0)===2 && out.readUInt32LE(8)<=out.length-12 && out.subarray(12,17).toString()==='<?xml');
    if(/\.(xml|rels)$/i.test(name)) xml(out,Parser,(tag,depth)=>{
      const attr=k=>tag.attributes[k]?.value;
      if(name==='[Content_Types].xml') {
        if(tag.local==='Default' && attr('Extension')==='bin' && attr('ContentType')===office+'presentationml.printerSettings')printerType=true;
        check(!/macroenabled|vbaProject|activeX|oleObject/i.test(attr('ContentType')||''));
        if(tag.uri==='http://schemas.openxmlformats.org/package/2006/content-types' && tag.local==='Override' &&
          attr('PartName')==='/'+main && attr('ContentType')===academicMime[format]+'.main+xml') hasType=true;
      }
      if(name==='_rels/.rels' && tag.uri==='http://schemas.openxmlformats.org/package/2006/relationships' &&
        tag.local==='Relationship' && attr('Type')==='http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument' &&
        [main,'/'+main].includes(attr('Target')) && (!attr('TargetMode')||attr('TargetMode')==='Internal')) hasRelation=true;
      if(name===main && depth===1) hasMain=tag.local===root && tag.uri==='http://schemas.openxmlformats.org/'+family+'/2006/main';
    });
    offset+=46+n+b.readUInt16LE(offset+30)+b.readUInt16LE(offset+32);
  }
  ranges.sort((a,b)=>a[0]-b[0]);
  check(ranges.every((r,i)=>!i || ranges[i-1][1]<=r[0]) && offset===end && hasMain && hasType && hasRelation && (!printerData || printerType));
}
async function validatePdf(b,lib) {
  check(/^%PDF-(1\.[0-7]|2\.0)\b/.test(b.subarray(0,16).toString('ascii')));
  const trailer=/startxref\s+(\d+)\s+%%EOF\s*$/.exec(b.subarray(-2048).toString('ascii'));
  const offset=trailer?Number(trailer[1]):-1;
  check(offset>=0 && b.subarray(offset,offset+4).equals(Buffer.from('xref')));
  // In a classic PDF, whitespace after the final trailer dictionary carries
  // no object offsets. Removing only that padding from the parser copy avoids
  // walking millions of whitespace tokens in a bounded Edge worker.
  const marker=b.lastIndexOf('startxref'),endDict=b.lastIndexOf('>>',marker);
  const compact=endDict>offset && marker-endDict>4096 &&
    !/[^\x00\t\n\f\r ]/.test(new TextDecoder().decode(b.subarray(endDict+2,marker)));
  const parserInput=compact?Buffer.concat([b.subarray(0,endDict+2),Buffer.from('\n'),b.subarray(marker)]):b;
  const raw=new TextDecoder('windows-1252').decode(parserInput);
  const canonical=raw.replace(/#([a-fA-F0-9]{2})/g,(_,n)=>String.fromCharCode(parseInt(n,16)));
  check(!/\/(?:ObjStm|XRef|Encrypt|JavaScript|JS|OpenAction|AA|Launch|EmbeddedFile|RichMedia|XFA|JBIG2Decode|JPXDecode)\b/.test(canonical));
  check((raw.match(/\bobj\b/g)||[]).length<=24000);
  const doc=await lib.PDFDocument.load(parserInput,{throwOnInvalidObject:true,updateMetadata:false,capNumbers:true});
  const objects=doc.context.enumerateIndirectObjects();
  check(objects.length>0 && objects.length<=24000);
  let expanded=0;
  for(const [,obj] of objects) if(obj instanceof lib.PDFRawStream) {
    const filter=obj.dict.get(lib.PDFName.of('Filter'))?.toString();
    const bytes=obj.getContents();
    if(filter==='/FlateDecode' || filter==='[ /FlateDecode ]') {
      expanded+=inflateSync(bytes,{maxOutputLength:Math.max(1,Math.min(maxEntry,maxExpanded-expanded))}).length;
    } else {
      check(!filter || filter==='/DCTDecode');
      expanded+=bytes.length;
    }
    check(expanded<=maxExpanded);
  }
  // Traverse the page tree with a depth limit and cycle detection before any recursive library page calls.
  const visited=new Set();
  function pages(node,depth) {
    check(node instanceof lib.PDFDict && depth<=64 && !visited.has(node)); visited.add(node);
    if(node.get(lib.PDFName.of('Type'))?.toString()==='/Page') return 1;
    const kids=node.lookup(lib.PDFName.of('Kids')); check(kids instanceof lib.PDFArray && kids.size()<=4000);
    let count=0;
    for(let i=0;i<kids.size();i++) count+=pages(kids.lookup(i),depth+1);
    return count;
  }
  const count=pages(doc.catalog.Pages(),0);
  check(count>=1 && count<=4000);
}
export async function validateAcademic(bytes,format,mime,parsers) {
  try {
    check(Object.hasOwn(academicMime,format) && mime===academicMime[format] && bytes?.length>0 && bytes.length<=academicLimit);
    const buffer=Buffer.from(bytes.buffer,bytes.byteOffset,bytes.byteLength);
    if(format==='pdf') await validatePdf(buffer,parsers.pdf);
    else validateOffice(buffer,format,parsers.xml);
    return {format,size:buffer.length,digest:createHash('sha256').update(buffer).digest('hex')};
  } catch { throw new CampusError('invalid-argument','This file is damaged, unsupported, or exceeds the academic file limits.'); }
}
