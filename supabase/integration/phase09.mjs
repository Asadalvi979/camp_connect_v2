// Real member tokens, owner-checked local services and synthetic data only.
import assert from 'node:assert/strict';
import {createHash,randomUUID} from 'node:crypto';
import {readFile,writeFile} from 'node:fs/promises';
import postgres from 'postgres';
import {fixturePassword,localTarget} from './local-target.mjs';
import {socketJoin} from './transport.mjs';

const cfg=await localTarget(), password=await fixturePassword();
const sql=postgres(cfg.DB_URL,{max:2,prepare:false,onnotice(){}});
const sha=data=>createHash('sha256').update(data).digest('hex');
const suffix=randomUUID().slice(0,8);
const categoryId='08000000-0000-4000-8000-000000000052';
const images=await Promise.all(['morning','evening'].map(name=>
  readFile(new URL('./fixtures/'+name+'.png',import.meta.url))));

async function request(path,actor,body,bytes=false){
  return fetch(new URL(path,cfg.API_URL),{method:body===undefined?'GET':'POST',redirect:'error',signal:AbortSignal.timeout(45000),
    headers:{apikey:cfg.PUBLISHABLE_KEY,...(actor?{authorization:'Bearer '+actor.token}:{}),'Content-Type':bytes?'image/png':'application/json'},
    body:body===undefined?undefined:bytes?body:JSON.stringify(body)});
}
async function success(response){
  const r=await response;
  if(!r.ok)throw Error('Expected success, HTTP '+r.status);
  return r.json();
}
async function login(email){
  const s=await success(request('/auth/v1/token?grant_type=password',null,{email,password}));
  const [a]=await sql`select epoch from campus_private.accounts where uid=${s.user.id}`;
  return {uid:s.user.id,token:s.access_token,epoch:Number(a.epoch)};
}
const edge=(actor,action,data={})=>request('/functions/v1/campus',actor,{action,data});
const command=(actor,action,data)=>success(edge(actor,action,data));
const key=(group,post,author,bytes)=>[group,post,author.uid,sha(bytes)+'.png'].join('/');
const object=path=>'/storage/v1/object/community-post-photos/'+path;
const rows=(actor,col,id)=>success(request('/rest/v1/campus_records?'+new URLSearchParams({collection:'eq.'+col,id:'eq.'+id,select:'data'}),actor));
let stage='setup';
async function check(name,fn){stage=name;await fn();console.log('PASSED',name);}
try{
 const owner=await login('p03-student@student.riphahsahiwal.edu.pk'),peer=await login('p03-alumni@campconnect.invalid'),
  admin=await login('p03-admin@campconnect.invalid'),outsider=await login('p03-outsider@student.riphahsahiwal.edu.pk'),
  pending=await login('p03-pending@campconnect.invalid');
 if(process.argv.includes('--community-realtime')){
   for(let i=1;i<=3;i++)await check('private-topic fresh connection and authorization '+i,async()=>{
     for (const [actor,label,expected] of [[owner,'owner','ok'],[outsider,'unrelated member','error']]) {
       stage='private-topic '+label+' acknowledgement '+i;
       const started=Date.now();
       const result=await socketJoin(cfg,actor.token,'campus-user-'+owner.uid);
       assert.equal(result,expected);
       console.log('Observed',label,'join result',result,'after',Date.now()-started,'ms');
     }
   });
 }else{
 const form={name:'Journal studio '+suffix,description:'A synthetic campus discussion about writing and photography.',categoryId,
   audience:'Campus',privacy:'Private',rules:'Share work you own and credit your sources.',operationId:'studio-'+suffix};
 let group,open,post,album,albumPaths,comment;
 const membership=(actor,communityId,join=true)=>command(actor,'setCommunityMembership',{communityId,join});
 const states=async actor=>(await command(actor,'communityGovernance')).memberships;
 const approve=async actor=>{
   await membership(actor,group);
   const m=(await states(admin)).find(m=>m.communityId===group&&m.memberId===actor.uid);
   assert.equal(m.state,'Requested');
   await command(admin,'decideMembership',{communityId:group,memberId:actor.uid,revision:m.revision,decision:'approve',reason:'Synthetic request reviewed.'});
 };
 const envelope=(actor,payload,operation=randomUUID())=>({kind:'post',owner:actor.uid,epoch:actor.epoch,operation,payload});
 const publish=async(text,photos,heading,operation=randomUUID())=>{
   const postId=sha(owner.uid+':'+operation),paths=[];
   for(const bytes of photos){
     const path=key(group,postId,owner,bytes);paths.push(path);
     assert.ok((await request(object(path),owner,bytes,true)).ok);
   }
   const e=envelope(owner,{communityId:group,title:heading,content:text,...(paths.length?{photoPaths:paths}:{})},operation);
   assert.equal((await command(owner,'submitDraft',e)).id,postId);
   assert.deepEqual(await command(owner,'resolveDraft',e),{confirmed:true,id:postId});
   return {postId,paths,submission:e};
 };
 const focused = process.argv.includes('--community-author');
 if (!focused) {
 await check('General Campus activation and admin-only catalog-backed creation',async()=>{
   assert.ok((await states(owner)).some(m=>m.communityId==='general-campus-system'&&m.state==='Joined'));
   assert.equal((await edge(owner,'createCommunity',form)).status,403);
   group=(await command(admin,'createCommunity',form)).id;
   open=(await command(admin,'createCommunity',{...form,name:'Open studio '+suffix,privacy:'General',operationId:'open-'+suffix})).id;
   assert.equal((await membership(owner,open)).state,'Joined');
   assert.equal((await membership(owner,group)).state,'Requested');
   assert.equal((await edge(owner,'publishPost',{communityId:group,title:'',content:'Pending',operationId:'before'})).status,403);
   await approve(owner);await approve(peer);
 });
 await check('Admin artwork staging, validated discovery images and removal from active metadata',async()=>{
   const operation='art-'+suffix,id=sha(admin.uid+':'+operation),base='/storage/v1/object/community-artwork/';
   const path=bytes=>[id,admin.uid,sha(bytes)+'.png'].join('/');
   const write=(actor,bytes)=>request(base+path(bytes),actor,bytes,true);
   assert.ok(!(await write(owner,images[0])).ok);
   const invalid=Buffer.from('Not an image');
   for(const bytes of [...images,invalid])assert.ok((await write(admin,bytes)).ok);
   assert.ok(!(await request(base+path(images[0]),owner)).ok);
   const artForm={...form,name:'Studio artwork '+suffix,operationId:operation,
      imagePath:path(images[0]),coverPath:path(images[1])};
   assert.equal((await edge(admin,'createCommunity',{...artForm,coverPath:path(invalid)})).status,400);
   assert.equal((await rows(owner,'communities',id)).length,0);
   assert.equal((await command(admin,'createCommunity',artForm)).id,id);
   assert.equal((await command(admin,'createCommunity',artForm)).id,id);
   const [visible]=await rows(owner,'communities',id);
   assert.equal(visible.data.coverPath,artForm.coverPath);
   for(const bytes of images){
     assert.equal(sha(Buffer.from(await (await request(base+path(bytes),owner)).arrayBuffer())),sha(bytes));
     assert.ok(!(await request(base+path(bytes),pending)).ok);
   }
   assert.ok(!(await request('/storage/v1/object/sign/community-artwork/'+artForm.imagePath,owner,{expiresIn:60})).ok);
   await command(admin,'updateCommunity',{...artForm,communityId:id,revision:1,coverPath:null});
   assert.ok(!(await request(base+artForm.coverPath,owner)).ok);
   assert.ok((await request(base+artForm.imagePath,owner)).ok);
   await command(admin,'communityStatus',{communityId:id,revision:2,status:'Archived',reason:'Artwork test complete.'});
   assert.ok(!(await request(base+artForm.imagePath,owner)).ok);
   const paths=[];
   for(const bytes of images){
     const approved=[group,admin.uid,sha(bytes)+'.png'].join('/');
     assert.ok((await request(base+approved,admin,bytes,true)).ok);
     paths.push(approved);
   }
   await command(admin,'updateCommunity',{...form,communityId:group,revision:1,imagePath:paths[0],coverPath:paths[1]});
 });
 await check('authorized text-only, image-only, captioned single image and ordered multi-image receipts',async()=>{
   post=(await publish('What makes a campus photograph memorable?',[],'Campus photography')).postId;
   await publish('',images.slice(0,1),'');
   await publish('A field note from our workshop.',images.slice(1),'Field notes');
   ({postId:album,paths:albumPaths}=await publish('Two sample frames, in composer order.',images.toReversed(),'Campus album'));
   const media=await sql`select object_name from campus_private.community_media where community_id=${group} and post_id=${album} order by position`;
   assert.deepEqual(media.map(m=>m.object_name),albumPaths);
   for(const [i,p] of albumPaths.entries())assert.equal(sha(Buffer.from(await (await request(object(p),peer)).arrayBuffer())),sha(images.toReversed()[i]));
 });
 await check('optional post category, immutable receipts, retirement, author edits and clearing',async()=>{
   const id=randomUUID(),name='Studio '+suffix,collection='communities/'+group+'/posts';
   await sql`insert into campus_private.catalog_items(id,kind,domain,name,active,provenance)
     values(${id},'category','community',${name},true,'synthetic')`;
   const payload={communityId:group,title:'',content:'Studio category exercise.',categoryId:id};
   const submitted=envelope(owner,payload);
   const receipt=await command(owner,'submitDraft',submitted);
   const projected=async()=> (await sql`select category_id from campus_private.community_posts
     where community_id=${group} and id=${receipt.id}`)[0].category_id;
   const saved=async()=> (await rows(owner,collection,receipt.id))[0].data;
   assert.equal((await saved()).categoryName,name);
   assert.equal((await saved()).categoryId,id);
   assert.equal(await projected(),id);
   assert.equal((await rows(owner,collection,post))[0].data.categoryId,undefined);
   assert.equal((await edge(owner,'submitDraft',{...submitted,payload:{...payload,categoryId:null}})).status,409);
   const wrong=envelope(owner,{...payload,categoryId:'08000000-0000-4000-8000-000000000050'});
   assert.equal((await edge(owner,'submitDraft',wrong)).status,400);
   assert.equal((await rows(owner,collection,sha(owner.uid+':'+wrong.operation))).length,0);
   await sql`update campus_private.catalog_items set active=false where id=${id}`;
   assert.deepEqual(await command(owner,'resolveDraft',submitted),receipt);
   assert.equal((await edge(owner,'submitDraft',envelope(owner,payload))).status,400);
   const edit=async(fields)=>command(owner,'submitDraft',envelope(owner,{communityId:group,
     editPostId:receipt.id,expectedUpdate:(await saved()).updatedAt,title:'',content:'Revised studio notes.',...fields}));
   await edit({});
   assert.equal((await saved()).categoryName,name);
   await edit({categoryId:null});
   assert.equal((await saved()).categoryName,null);
   assert.equal(await projected(),null);
 });
 await check('invalid bytes, foreign staging, missing upload and recovery under the same frozen operation',async()=>{
   const op=randomUUID(),id=sha(owner.uid+':'+op),bytes=Buffer.from('Synthetic file, intentionally not an image');
   const bad=key(group,id,owner,bytes);
   assert.ok((await request(object(bad),owner,bytes,true)).ok);
   const payload={communityId:group,title:'',content:'',photoPaths:[bad]};
   assert.equal((await edge(owner,'submitDraft',envelope(owner,payload,op))).status,400);
   assert.equal((await edge(owner,'submitDraft',envelope(owner,{...payload,photoPaths:[albumPaths[0]]},op))).status,400);
   assert.equal((await rows(peer,'communities/'+group+'/posts',id)).length,0);
   assert.equal((await request(object(bad),peer)).ok,false);
   assert.equal((await sql`select count(*)::int n from public.campus_records where collection='draftReceipts' and id=${op}`)[0].n,0);
   const recovery=randomUUID(),target=sha(owner.uid+':'+recovery),path=key(group,target,owner,images[0]);
   const e=envelope(owner,{...payload,photoPaths:[path]},recovery);
   assert.equal((await edge(owner,'submitDraft',e)).status,409);
   assert.ok((await request(object(path),owner,images[0],true)).ok);
   const [a,b]=await Promise.all([command(owner,'submitDraft',e),command(owner,'submitDraft',e)]);
   assert.equal(a.id,target);assert.deepEqual(a,b);
   const fresh=await login('p03-student@student.riphahsahiwal.edu.pk');
   assert.deepEqual(await command(fresh,'resolveDraft',JSON.parse(JSON.stringify(e))),a);
 });
 await check('existing post order edits, optimistic revision, trusted receipt and duplicate conflict',async()=>{
   const [r]=await rows(owner,'communities/'+group+'/posts',album);
   const e=envelope(owner,{communityId:group,title:'Campus album',content:'The selection in its original upload order.',
     editPostId:album,expectedUpdate:r.data.updatedAt,photoPaths:albumPaths.toReversed()});
   const result=await command(owner,'submitDraft',e);
   assert.equal(result.id,album);assert.deepEqual(await command(owner,'submitDraft',e),result);
   assert.equal((await edge(owner,'submitDraft',{...e,payload:{...e.payload,content:'Changed'}})).status,409);
   assert.deepEqual((await rows(owner,'communities/'+group+'/posts',album))[0].data.photoPaths,albumPaths.toReversed());
 });
 await check('one-level replies, reactions, report acknowledgement and reporter isolation',async()=>{
   const target={communityId:group,postId:post};
   ({commentId:comment}=await command(peer,'addComment',{...target,operationId:'comment',content:'The light on the library steps.'}));
   const reply=await command(owner,'addComment',{...target,operationId:'reply',parentId:comment,content:'I noticed the same detail.'});
   assert.equal((await edge(peer,'addComment',{...target,operationId:'deep',parentId:reply.commentId,content:'Deep reply'})).status,400);
   await Promise.all([1,2].map(()=>command(owner,'setPostReaction',{...target,commentId:comment,helpful:true})));
   assert.equal((await sql`select count(*)::int n from campus_private.community_reactions where community_id=${group} and post_id=${post} and comment_id=${comment} and actor=${owner.uid}`)[0].n,1);
   const totals=async(col,id)=> (await success(request('/rest/v1/campus_records?'+new URLSearchParams({
     collection:'eq.'+col,id:'eq.'+id,select:'campus_discussion_counts'}),owner)))[0].campus_discussion_counts;
   const posts='communities/'+group+'/posts',comments=posts+'/'+post+'/comments';
   assert.deepEqual(await totals(posts,post),{reactionCount:0,commentCount:2});
   assert.deepEqual(await totals(comments,comment),{reactionCount:1});
   await command(owner,'setPostReaction',{...target,commentId:comment,helpful:false});
   assert.deepEqual(await totals(comments,comment),{reactionCount:0});
   await command(owner,'setPostReaction',{...target,commentId:comment,helpful:true});
   await command(owner,'reportPost',{...target,commentId:comment,reason:'Synthetic review'});
   const rid=sha([owner.uid,group,post,comment].join(':'));
   assert.equal((await rows(peer,'reports',rid)).length,0);assert.equal((await rows(admin,'reports',rid)).length,1);
   assert.equal((await rows(peer,'communities/'+group+'/posts/'+post+'/comments',comment)).length,1);
 });
 await check('membership loss fences row, object, signing, Home and discussion commands with existing session',async()=>{
   const m=(await states(admin)).find(m=>m.communityId===group&&m.memberId===peer.uid);
   await command(admin,'decideMembership',{communityId:group,memberId:peer.uid,revision:m.revision,decision:'remove',reason:'Synthetic revocation review'});
   for(const actor of [peer,pending,outsider]){
     assert.equal((await rows(actor,'communities/'+group+'/posts',album)).length,0);
     assert.ok(!(await request(object(albumPaths[0]),actor)).ok);
     assert.equal((await edge(actor,'setPostReaction',{communityId:group,postId:post,helpful:true})).status,403);
   }
   assert.ok(!(await request(object(albumPaths[0]),null)).ok);
   assert.ok(!(await request('/storage/v1/object/sign/community-post-photos/'+albumPaths[0],owner,{expiresIn:60})).ok);
   assert.ok(!(await command(peer,'getHomeOverview')).activity.some(item=>item.id===group));
   assert.ok((await request(object(albumPaths[0]),owner)).ok);
 });
 await check('own pending request and suggestion remain independently reviewable',async()=>{
   await membership(outsider,group);
   const suggestion={id:randomUUID(),name:'Campus reading circle '+suffix,categoryId,purpose:'Read and discuss together.',justification:'A place for campus readers.'};
   await command(outsider,'suggestCommunity',suggestion);
   assert.ok((await command(outsider,'communityGovernance')).suggestions.some(s=>s.id===suggestion.id));
   assert.ok(!(await command(peer,'communityGovernance')).suggestions.some(s=>s.id===suggestion.id));
   await writeFile('phase09-render.json',JSON.stringify({group,open,post,album,name:form.name,openName:'Open studio '+suffix,suggestion:suggestion.name}),{mode:0o600});
 });
 await check('reviewed suggestions, eligible invitation lookup, acceptance and private admission',async()=>{
   const proposal={id:randomUUID(),name:'Invitation studio '+suffix,categoryId,purpose:'Test invited entry.',justification:'Synthetic workflow coverage.'};
   await command(owner,'suggestCommunity',proposal);
   const review={id:proposal.id,reason:'Reviewed the required details.',decision:'approve',community:{...form,name:proposal.name}};
   assert.equal((await edge(owner,'reviewSuggestion',review)).status,403);
   const {id}=await command(admin,'reviewSuggestion',review);
   const q={communityId:id,search:'TEST Phase 03 alumni'};
   assert.equal((await edge(owner,'communityInviteCandidates',q)).status,403);
   const person=(await command(admin,'communityInviteCandidates',q)).candidates.find(p=>p.memberId===peer.uid);
   assert.ok(person);assert.equal(person.revision,0);
   await command(admin,'decideMembership',{communityId:id,memberId:peer.uid,revision:0,decision:'invite',reason:'Invited for synthetic review.'});
   assert.equal((await edge(peer,'publishPost',{communityId:id,title:'',content:'Before accepting',operationId:randomUUID()})).status,403);
   assert.equal((await membership(peer,id)).state,'Joined');
   const {postId}=await command(peer,'publishPost',{communityId:id,title:'',content:'Accepted the invitation.',operationId:randomUUID()});
   assert.equal((await rows(peer,'communities/'+id+'/posts',postId)).length,1);
   await command(admin,'communityStatus',{communityId:id,revision:1,status:'Archived',reason:'Rehearsal finished.'});
   assert.equal((await rows(peer,'communities/'+id+'/posts',postId)).length,0);
 });
 } else {
   group = (await command(admin, 'createCommunity', form)).id;
   await approve(owner);
   await approve(peer);
 }
 await check('authors edit and remove their own comment and post; removed photos lose access', async () => {
   const {postId, paths, submission} = await publish('Revision exercise.', images.slice(0, 1), '');
   const target = {communityId: group, postId};
   const posts = 'communities/' + group + '/posts';
   const comments = posts + '/' + postId + '/comments';
   const created = await command(owner, 'addComment', {...target, operationId: randomUUID(), content: 'Initial comment'});
   const c = {...target, commentId: created.commentId};
   assert.equal((await edge(outsider, 'editComment', {...c, content: 'Changed'})).status, 403);
   if (focused) {
     assert.equal((await rows(peer, posts, postId)).length, 1);
     for (const [action, data] of [['editComment', c], ['editPost', target]]) {
       for (const remove of [false, true]) {
         const args = {...data, remove, content: 'Non-owner change'};
         if (action === 'editPost') args.title = '';
         const response = await edge(peer, action, args);
         console.log('OBSERVED joined non-owner', action, remove ? 'delete' : 'edit', 'HTTP', response.status);
         assert.equal(response.status, 403);
       }
     }
   }
   await command(owner, 'editComment', {...c, content: 'Edited comment'});
   assert.equal((await rows(owner, comments, c.commentId))[0].data.content, 'Edited comment');
   await command(owner, 'editComment', {...c, remove: true, content: ''});
   assert.equal((await rows(owner, comments, c.commentId)).length, 0);
   console.log('PASSED author comment edit and removal read back through REST');
   const current = (await rows(owner, posts, postId))[0].data;
   const edit = envelope(owner, {communityId: group, title: '', content: 'Owner revision', editPostId: postId,
     expectedUpdate: current.updatedAt, photoPaths: paths});
   const receipt = {confirmed: true, id: postId};
   assert.deepEqual(await command(owner, 'submitDraft', edit), receipt);
   assert.deepEqual(await command(owner, 'resolveDraft', edit), receipt);
   assert.deepEqual(await command(owner, 'submitDraft', edit), receipt);
   assert.equal((await rows(owner, posts, postId))[0].data.content, 'Owner revision');
   console.log('PASSED author post edit, exact receipt, replay and persisted content');
   async function readPhoto(actor, path, bytes) {
     const response = await request(object(path), actor);
     assert.equal(response.status, 200);
     assert.deepEqual(Buffer.from(await response.arrayBuffer()), bytes);
   }
   await readPhoto(owner, paths[0], images[0]);
   if (focused) await readPhoto(peer, paths[0], images[0]);
   await command(owner, 'editPost', {...target, remove: true, content: ''});
   assert.equal((await rows(owner, posts, postId)).length, 0);
   assert.deepEqual(await command(owner, 'submitDraft', submission), receipt);
   assert.equal((await rows(owner, posts, postId)).length, 0);
   for (const actor of focused ? [owner, peer, outsider] : [owner]) {
     const response = await request(object(paths[0]), actor);
     assert.ok([400, 403, 404].includes(response.status), 'Unexpected photo HTTP ' + response.status);
     console.log('OBSERVED removed photo', actor === owner ? 'author' : actor === peer ? 'joined peer' : 'outsider',
       'HTTP', response.status);
   }
   if (focused) {
     const control = await publish('Visible control.', images.slice(1), '');
     await readPhoto(peer, control.paths[0], images[1]);
     console.log('PASSED separate published photo remains byte-identical for the same joined peer');
   }
 });

 }
}catch(e){console.error('FAILED',stage,e.code==='ERR_ASSERTION'?e.code:e.name,/^(?:Expected success, HTTP \d+|socket timeout|socket error|socket closed before acknowledgement \(\d+\))$/.test(e.message)?e.message:'',e.stack?.match(/phase09\.mjs:\d+/)?.[0]??'');process.exitCode=1;}
finally{await sql.end();}
