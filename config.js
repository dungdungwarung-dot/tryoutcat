// Isi dari Supabase: Project Settings -> API. Pakai kunci "anon"/"publishable", JANGAN "service_role"/"secret".
const SUPABASE_URL='https://hmpeptwktmunaobbokxn.supabase.co';
const SUPABASE_KEY='sb_publishable_WEhGZdoaOppOL3jgDgmhFg_qetXSZWB';
async function rpc(f,a){
  const r=await fetch(SUPABASE_URL+'/rest/v1/rpc/'+f,{method:'POST',headers:{apikey:SUPABASE_KEY,'Content-Type':'application/json'},body:JSON.stringify(a)});
  const t=await r.text(),d=t?JSON.parse(t):null;
  if(!r.ok)throw Error(d?.message||'Server menolak permintaan.');
  return d;
}
