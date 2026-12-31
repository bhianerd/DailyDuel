const {JSDOM}=require('jsdom');
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const root=path.join(__dirname,'../docs');
const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
const dom=new JSDOM(html,{runScripts:'outside-only',url:'https://example.test/#tries=3'});
const w=dom.window,d=w.document,posts=[];
Object.assign(w,{TextEncoder,TextDecoder,scrollTo(){},webkit:{messageHandlers:{duel:{postMessage:v=>{if(v.action==='share')posts.push(v)}}}}});
w.HTMLElement.prototype.scrollIntoView=()=>{};
const wait = new Promise((resolve,reject)=>{
 const observer=new w.MutationObserver(()=>{observer.disconnect();resolve()});
 observer.observe(d.querySelector('#guide'),{childList:true});
 w.console.error=reject;
});
w.eval(['vendor/core.js','engine.js','match.js'].map(f=>fs.readFileSync(path.join(root,f),'utf8')).join('\n'));
function tap(selector){const element=d.querySelector(selector);assert(element&&!element.disabled,selector);element.click()}
function contains(id,str){assert(d.querySelector(id).textContent.includes(str),id+' missing '+str)}
(async()=>{
 await wait;
 contains('#compare','Friend solved in 3');
 tap('#share');assert.equal(posts[0].tries,0);
 tap('#hand button');tap('#mine button');tap('#rival button');contains('#result','Turn over');
 tap('#restart');contains('#compare','Try 2');
 tap('#hand button');tap('.spell');tap('#mine button');tap('#rival button[aria-label^="Effect"]');
 contains('#result','Victory');contains('#guide','2000');contains('#compare','You win');
 tap('#share');assert.equal(posts[1].tries,2);
 tap('#reveal');tap('#other');assert(d.querySelector('#share').hidden);
 tap('#hand button:nth-of-type(2)');tap('.spell');tap('#mine button');tap('#rival button[aria-label^="Kinka"]');
 contains('#guide','1900');contains('#result','Victory');
 console.log("Web UI passed: loss, restart, real line, comparison, share, alternate trade");
 w.close()
})().catch(e=>{console.error(e);process.exitCode=1});
