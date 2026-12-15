'use strict';
const path=require('path');
const zp=require(path.resolve(__dirname,'../../../zip.js'));
const T=process.env.GITHUB_TOKEN, R='004124/DSWatermark';
(async()=>{
  const race=(p,ms)=>Promise.race([p,new Promise((_,r)=>setTimeout(()=>r(new Error('timeout')),ms))]);
  const runs=await (await race(fetch(`https://api.github.com/repos/${R}/actions/runs?per_page=5`,{headers:{Authorization:'Bearer '+T,'User-Agent':'dsh'}}),12000)).json();
  const run=runs.workflow_runs.find(r=>r.conclusion && r.conclusion!=='success') || runs.workflow_runs[0];
  console.log('run', run.id, run.status, run.conclusion, run.head_sha.slice(0,8));
  const lr=await race(fetch(`https://api.github.com/repos/${R}/actions/runs/${run.id}/logs`,{headers:{Authorization:'Bearer '+T,'User-Agent':'dsh'},redirect:'manual'}),12000);
  let buf;
  if(lr.status>=300&&lr.status<400){const r2=await race(fetch(lr.headers.get('location')),15000); buf=Buffer.from(await race(r2.arrayBuffer(),15000));}
  else buf=Buffer.from(await race(lr.arrayBuffer(),15000));
  if(buf.length<100){console.log('empty logs', buf.length);return;}
  const es=zp.readZip(buf);
  const seen=new Set();
  for(const e of es){
    const lines=zp.entryData(buf,e).toString('utf8').split('\n');
    for(const l of lines){
      const m=l.match(/(error:[^\n]*)/);
      if(m){const clean=l.replace(/^\S+Z\s/,'').trim(); if(!seen.has(clean)){seen.add(clean);console.log('! '+clean.slice(0,320));}}
    }
  }
})().catch(e=>console.log('ERR',e.message));
