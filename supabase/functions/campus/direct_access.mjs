import {CampusError,db} from './database.mjs';
export const query=(sql,params=[])=>db.accountQuery(sql,params);
export function fail(code,message){throw new CampusError(code,message);}
export function identifier(v){
  if(typeof v!=='string'||!v.length||v.length>128||v.includes('/')) fail('invalid-argument','Invalid identifier.');
  return v;
}
export const uuid=v=>typeof v==='string'&&/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(v);
export function fields(data,allowed){
  if(Object.keys(data).some(k=>!allowed.includes(k))) fail('invalid-argument','Unexpected messaging field.');
}
export function requiredText(v,max){
  if(typeof v!=='string'||!v.trim()||v.trim().length>max)fail('invalid-argument','Check the text and its length.');
  return v.trim();
}
export async function access(auth,id,{write=false,send=false,history=false}={}){
  identifier(id);
  if(write) await query('select id from campus_private.direct_pairs where id=$1 and $2 in (low_uid,high_uid) for update',[id,auth.uid]);
  const [row]=await query('select * from campus_private.direct_access where id=$1 and viewer=$2',[id,auth.uid]);
  if(!row||history&&!row.granted||send&&(!row.granted||row.blocked||!row.available))
    fail('permission-denied','Conversation unavailable for this action.');
  return row;
}
export async function signal(id){
  await query("select realtime.send('{}'::jsonb,'changed','campus-user-'||v.uid::text,true) from campus_private.direct_pairs p cross join lateral(values(p.low_uid),(p.high_uid)) v(uid) where p.id=$1",[id]);
}
export async function touch(id){
  await query('update campus_private.direct_pairs set changed_at=clock_timestamp() where id=$1',[id]);
  await query('select campus_private.refresh_direct_projection($1)',[id]);
}

// Both callers supply trusted SQL column names. No request value is interpolated.
export function withinDeletionWindow(sentAt, checkedAt = 'clock_timestamp()') {
  return `(${checkedAt} < ${sentAt} + interval '24 hours')`;
}
