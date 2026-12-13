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
