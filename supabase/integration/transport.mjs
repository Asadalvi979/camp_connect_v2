async function readJson(response){if(!response.ok)throw Error('Mailpit HTTP '+response.status);return response.json();}
export async function socketJoin(cfg, token, topic, timeoutMs=15000) {
  const u=new URL('/realtime/v1/websocket',cfg.API_URL);u.protocol='ws:';u.searchParams.set('apikey',cfg.PUBLISHABLE_KEY);u.searchParams.set('vsn','1.0.0');
  return new Promise((resolve,reject)=>{
    const s=new WebSocket(u);
    const timer=setTimeout(()=>{s.close();reject(Error('socket timeout'));},timeoutMs);
    s.onopen=()=>s.send(JSON.stringify({topic:'realtime:'+topic,event:'phx_join',ref:'1',join_ref:'1',
      payload:{config:{private:true,broadcast:{self:false,ack:false},presence:{enabled:false},postgres_changes:[]},access_token:token}}));
    s.onmessage=({data})=>{const msg=JSON.parse(data);if(msg.event==='phx_reply'&&msg.ref==='1'){
      clearTimeout(timer);s.close();
      const {status,response}=msg.payload;
      if(status==='error'&&!/unauthorized|do not have permissions|not authorized/i.test(String(response?.reason??response?.message??''))){
        reject(Error('join failed without an authorization denial'));return;
      }
      resolve(status);}};
    s.onerror=()=>{clearTimeout(timer);reject(Error('socket error'));};
    s.onclose=({code})=>{clearTimeout(timer);reject(Error('socket closed before acknowledgement ('+code+')'));};
  });
}
export async function otpFor(cfg,address, since, excluded) {
  const url=new URL('/api/v1/search',cfg.MAILPIT_URL);url.searchParams.set('query','to:'+address);
  for(let i=0;i<30;i++){
    const list=await readJson(await fetch(url,{redirect:'error',signal:AbortSignal.timeout(5000)}));
    for(const m of list.messages||[]){
      if(excluded.has(m.ID)|| Date.parse(m.Created)<since-2000)continue;
      const msg=await readJson(await fetch(new URL('/api/v1/message/'+encodeURIComponent(m.ID),cfg.MAILPIT_URL),{redirect:'error'}));
      const code=(msg.Text||msg.HTML||'').match(/\b\d{6}\b/);
      if(code){excluded.add(m.ID);return code[0];}
    }
    await new Promise(r=>setTimeout(r,500));
  }
  throw Error('Captured OTP unavailable');
}
