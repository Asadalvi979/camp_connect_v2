import {PDFDocument} from 'pdf-lib';
import {Buffer} from 'node:buffer';
export async function samplePdf(length) {
  const doc=await PDFDocument.create();
  doc.addPage([360,480]).drawText('CampConnect academic resource - synthetic fixture',{x:24,y:360,size:12});
  const original=Buffer.from(await doc.save({useObjectStreams:false}));
  if(!length) return original;
  // PDF whitespace before startxref leaves all indirect-object and xref offsets valid.
  const end=original.lastIndexOf('startxref');
  return Buffer.concat([original.subarray(0,end),Buffer.alloc(length-original.length,32),original.subarray(end)]);
}
