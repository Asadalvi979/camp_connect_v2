import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import * as pdf from 'pdf-lib';
import {SaxesParser} from 'saxes';
import {validateAcademic,academicMime} from '../functions/campus/academic_validation.mjs';
import {samplePdf} from '../integration/academic-fixtures.mjs';
const validate=(b,f,m=academicMime[f])=>validateAcademic(b,f,m,{pdf,xml:SaxesParser});
for(const ext of ['docx','pptx','xlsx']) test('Structural validation of a real synthetic '+ext+' package',async()=>{
  const b=await readFile(new URL('../integration/fixtures/academic.'+ext,import.meta.url));
  assert.equal((await validate(b,ext)).size,b.length);
  await assert.rejects(validate(b,ext==='xlsx'?'docx':'xlsx'));
  await assert.rejects(validate(b.subarray(0,b.length-20),ext));
});
test('A09 exact decimal byte boundaries and basic format controls',async()=>{
  for(const size of [9999999,10000000]) assert.equal((await validate(await samplePdf(size),'pdf')).size,size);
  await assert.rejects(validate(await samplePdf(10000001),'pdf'));
  await assert.rejects(validate(Buffer.from('Study notes'),'pdf'));
  await assert.rejects(validate(await samplePdf(),'pdf','text/plain'));
  await assert.rejects(validate(Buffer.alloc(0),'xlsx'));
});

test('Office decompression is bounded by each advertised part size',async()=>{
  const source=await readFile(new URL('../integration/fixtures/academic.docx',import.meta.url));
  await validate(source,'docx');
  // Exercise a one-byte metadata discrepancy on the ordinary synthetic handout.
  // Both runs use the same small compressed document.
  const copy=Buffer.from(source);
  const end=copy.lastIndexOf(Buffer.from([80,75,5,6]));
  let entry=copy.readUInt32LE(end+16);
  let checked=false;
  while(entry<end){
    assert.equal(copy.readUInt32LE(entry),0x02014b50);
    const nameLength=copy.readUInt16LE(entry+28);
    const name=copy.subarray(entry+46,entry+46+nameLength).toString();
    if(name==='word/document.xml'){
      assert.equal(copy.readUInt16LE(entry+10),8);
      const actual=copy.readUInt32LE(entry+24);
      assert.ok(actual>1 && actual<200000);
      copy.writeUInt32LE(actual-1,entry+24);
      checked=true;
      break;
    }
    entry+=46+nameLength+copy.readUInt16LE(entry+30)+copy.readUInt16LE(entry+32);
  }
  assert.equal(checked,true);
  await assert.rejects(validate(copy,'docx'),{code:'invalid-argument'});
});
