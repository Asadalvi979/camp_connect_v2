import {randomUUID} from 'node:crypto';
export async function seedDirectHistory(sql,fixtureAccount){
  const ids=Array.from({length:4},()=>randomUUID());
  for(const uid of ids){
    await sql.query('insert into auth.users(id,email,email_confirmed_at) values($1,$2,now())',[uid,uid+'@example.invalid']);
    await fixtureAccount(sql.query.bind(sql),{uid,details:{name:'Historical participant'}});
  }
  const put=(collection,id,data)=>sql.query('insert into public.campus_records values($1,$2,$3::text::jsonb)',[collection,id,JSON.stringify(data)]);
  const common={status:'Accepted',authorization:'Message request',intro:'Can we compare notes?',createdAt:100000,updatedAt:200000};
  await put('conversations','original',{...common,participants:ids.slice(0,2),requesterId:ids[0],recipientId:ids[1],blockedBy:{[ids[1]]:true}});
  for(const id of ['duplicate','reverse'])await put('conversations',id,{...common,participants:id==='reverse'?ids.slice(2).reverse():ids.slice(2)});
  await put('conversations','unproven',{status:'Accepted',participants:[ids[0],ids[3]],updatedAt:6000});
  const msg={senderId:ids[0],createdAt:120000,sequence:1,removed:false,content:'Historical message'};
  await put('conversations/original/messages','retained',msg);
  await put('conversations/original/messages','deleted',{...msg,sequence:2,removed:true});
  await put('conversations/original/messages','held',{...msg,sequence:3,fileUrl:'legacy reference'});
}
