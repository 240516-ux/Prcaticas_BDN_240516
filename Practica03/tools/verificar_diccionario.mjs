import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
const skill=process.env.ARCHIFY_SKILL_ROOT||path.join(os.homedir(),'.agents','skills','archify');
const {ChromeVisualBrowser,findChrome}=await import(pathToFileURL(path.join(skill,'bin','visual-check.mjs')));
const root=process.cwd(),out=path.resolve(process.argv[2]||'.archify/diccionario-resultados-20261209');fs.mkdirSync(out,{recursive:true});
const counts=JSON.parse(fs.readFileSync('Practica03/docs/conteos_vps.json','utf8')).counts;
const html=fs.readFileSync('Practica03/docs/diccionario_datos.html','utf8');
assert(!html.includes('Muestra no publicada'));assert(!html.includes('__'));assert.equal(Object.keys(counts).length,25);
for(const match of html.matchAll(/(?:src|href)="([^"]+)"/g)){
 const ref=match[1];if(!ref||ref.startsWith('#')||/^https?:/.test(ref))continue;
 assert(fs.existsSync(path.resolve('Practica03/docs',ref)),`Enlace local inexistente: ${ref}`);
}
const browser=new ChromeVisualBrowser(findChrome());const results=[];
try{
 const session=await browser.sessionPromise,send=(method,params={})=>browser.cdp.send(method,params,session);
 const evaluate=async expression=>{const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});if(r.exceptionDetails)throw Error(JSON.stringify(r.exceptionDetails));return r.result.value};
 await send('Emulation.setEmulatedMedia',{features:[{name:'prefers-reduced-motion',value:'reduce'}]});
 for(const width of [1440,390]){
  await send('Emulation.setDeviceMetricsOverride',{width,height:1000,deviceScaleFactor:1,mobile:false});
  const loaded=browser.cdp.waitFor('Page.loadEventFired',session);await send('Page.navigate',{url:process.env.DICTIONARY_URL||pathToFileURL(path.join(root,'Practica03/docs/diccionario_datos.html')).href});await loaded;
  const checks=await evaluate(`(async()=>{
   const q=s=>document.querySelector(s),qa=s=>[...document.querySelectorAll(s)],input=(id,v)=>{q(id).value=v;q(id).dispatchEvent(new Event('input',{bubbles:true}))};
   const images=qa('.evidence-card img');for(const img of images)img.loading='eager';await Promise.all(images.map(img=>img.decode()));
   const r={width:innerWidth,tables:qa('.table-card').length,fields:qa('.field-details tbody tr').length,cases:qa('.case-detail').length,images:images.length,imagesLoaded:images.every(i=>i.naturalWidth>0),overflow:document.documentElement.scrollWidth>innerWidth};
   r.counts=Object.fromEntries(qa('.inventory-table tbody tr').map(tr=>[tr.querySelector('code').textContent,Number(tr.cells[3].textContent.replace(/[^0-9]/g,''))]));
   if(innerWidth<801){r.drawerInitiallyClosed=getComputedStyle(q('.sidebar')).display==='none';q('#menu-toggle').click();r.drawerOpen=q('#menu-toggle').getAttribute('aria-expanded')==='true';}else{const s=q('.sidebar').getBoundingClientRect();r.fullLeftPanel=s.left===0&&s.top===0&&Math.abs(s.height-innerHeight)<1;}
   input('#nav-search','user_payment');r.menuSearch=qa('.nav-domain:not([hidden]) li:not([hidden])').length===1;
   q('.nav-domain [data-table="tbd_user_payment_methods"]').click();r.tableNavigation=q('#tbd_user_payment_methods').open;
   if(innerWidth<801)r.drawerClosesOnSelection=getComputedStyle(q('.sidebar')).display==='none';
   input('#search','rejection_reason');r.fieldSearch=qa('.table-card:not([hidden])').length===1&&!q('#tb_payment_transaction').hidden;
   q('#clear').click();q('#module').value='Pagos';q('#module').dispatchEvent(new Event('change'));r.moduleFilter=qa('.table-card:not([hidden])').length===4;q('#clear').click();
   q('[data-image]').click();await q('#image-full').decode();r.imageDialog=q('#image-dialog').open&&q('#image-full').naturalWidth>0;q('#image-close').click();r.imageCloses=!q('#image-dialog').open;
   q('#clear').click();input('#nav-search','');scrollTo(0,0);await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)));return r;
  })()`);
  assert.equal(checks.tables,25);assert.equal(checks.fields,210);assert.equal(checks.cases,5);assert.equal(checks.images,7);assert.deepEqual(checks.counts,counts);assert(!checks.overflow);
  for(const key of ['imagesLoaded','menuSearch','tableNavigation','fieldSearch','moduleFilter','imageDialog','imageCloses'])assert(checks[key],key);
  if(width<801){assert(checks.drawerInitiallyClosed);assert(checks.drawerOpen);assert(checks.drawerClosesOnSelection)}else assert(checks.fullLeftPanel);
  const screenshot=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});fs.writeFileSync(path.join(out,`resumen-${width}.png`),Buffer.from(screenshot.data,'base64'));
  await evaluate(`document.querySelector('#caso-3').scrollIntoView({block:'start',behavior:'instant'});new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))`);
  const detail=await send('Page.captureScreenshot',{format:'png',captureBeyondViewport:false});fs.writeFileSync(path.join(out,`caso3-${width}.png`),Buffer.from(detail.data,'base64'));
  results.push(checks);
 }
 fs.writeFileSync(path.join(out,'verificacion-navegador.json'),JSON.stringify({ok:true,viewports:results},null,2));console.log(JSON.stringify({ok:true,viewports:results.map(({counts,...r})=>r)}));
}finally{await browser.close()}
