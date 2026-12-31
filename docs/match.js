// SPDX-License-Identifier: AGPL-3.0-or-later
"use strict";
const el = id => document.getElementById(id);
const bridge = window.webkit?.messageHandlers?.duel;
const params = new URLSearchParams(location.hash.slice(1));
const valid = n => /^[1-9]\d{0,5}$/.test(n || "") ? Number(n) : 0;
const friend = valid(params.get("tries"));
const palette = ["#ace8fd","#ffe398","#acffe7","#ffaab6","#e0c4ff"];
const storageKey = "dailyduel.ycs2012.round10.v1";
let lib, duel, state, alternate=false;
let tries=1, score=0, started=false;
try {
  const save = JSON.parse(localStorage.getItem(storageKey) || "{}");
  score = valid(save.score);
  tries = valid(save.tries) || 1;
  started = !!save.started;
} catch {} // Offline previews can have storage disabled.
function save(){
  try{localStorage.setItem(storageKey, JSON.stringify({tries,score,started}))}catch{}
}
function attempt(n){return n+" "+(n===1?"try":"tries")}
function card(code, action){
  const b = document.createElement(code?"button":"div");
  if(!code){b.className="zone";b.textContent="◇";b.setAttribute("aria-hidden","true");return b}
  const {name,attack}=LastDraw.cards.get(code);
  b.className="card"+(code===103?" spell":"");
  b.style.setProperty("--art",palette[code-101]);
  const stats=code===103?"SPELL":attack+" ATK";
  b.innerHTML='<svg aria-hidden="true" viewBox="0 0 64 64"><use href="#i'+code+'"/></svg>'+
    '<span class="name">'+name+'</span><span class="stat">'+stats+'</span>';
  b.setAttribute("aria-label", name+", "+stats);
  b.disabled=!action;
  if(action)b.onclick=()=>move(action,code);
  return b;
}
function move(action,code){
  try {
    state=duel.play(action,code);
    if(!alternate){
      started=true;
      if(state.won&&!score)score=tries;
      save();
    }
    el("hintText").hidden=true;
    draw();
  }catch(e){failure(e)}
}
function draw(){
  const s=state;
  el("rival").replaceChildren(...s.opponent.map(id=>card(id,s.targets.includes(id)?"target":null)));
  el("mine").replaceChildren(...s.you.map(id=>card(id,s.canAttack?"attack":null)));
  el("hand").replaceChildren(...s.hand.map(id=>card(id,s.summons.includes(id)?"summon":id===103&&s.canSwap?"swap":null)));
  for(const [i,id,bar] of [[0,"me","blue"],[1,"opp","red"]]){
    const value = s.damaged===i ? Math.max(0,1600-s.damage) : 1600;
    el(id).textContent=value.toLocaleString("en-US")+" LP";
    el(bar).style.opacity=.14+.86*value/1600;
  }
  el("remaining").textContent=s.summons.length?"1 Normal Summon":"Normal Summon used";
  el("guide").textContent=s.finished?
    s.attack+" − "+s.defending+" = "+s.damage+" damage to "+(s.damaged===0?"you.":"Lopez."):
    s.targets.length?"Choose a monster to attack.":
    s.canSwap?"Play Creature Swap or tap your monster to attack.":
    s.canAttack?"You received "+LastDraw.cards.get(s.you.find(Boolean)).name+". Tap it to attack.":
    "Normal Summon one monster in Attack Position.";
  el("play").hidden=s.finished;
  el("result").hidden=!s.finished;
  if(s.finished){
    const text=s.won?(alternate?"Lopez traded away his stronger monster in this replay.":
      "Rush Rhino gained 400 ATK during the Damage Step. "+(s.damage===1600?"Exactly enough!":"That was 400 more than you needed.")):
      "You ran out of attacks. Can you put a weaker target on the other side?";
    el("result").innerHTML="<h2>"+(s.won?"Victory in one turn!":"Turn over")+"</h2><p>"+text+"</p>";
  }
  el("hint").disabled=s.finished;
  el("restart").disabled=el("reveal").disabled=false;
  el("share").hidden=window.dailyPractice===true || alternate || (!bridge && !(location.protocol==="https:" && navigator.share));
  el("share").textContent=score?"Share result":"Challenge";
  el("compare").hidden=false;
  el("compare").textContent=alternate?"Practice · Lopez gives away Chaos Sorcerer":
    score&&friend?(score===friend?"Tie":score<friend?"You win":"Friend wins")+" · You "+score+" / Friend "+friend:
    score?"First solve · "+attempt(score):"Try "+tries+(friend?" · Friend solved in "+attempt(friend):"");
}
function failure(error){
  console.error(error);
  bridge?.postMessage({action:"failed"});
  el("guide").textContent="Couldn’t load this turn. Restart to try again.";
  el("restart").disabled=false;
}
function start(practice=false){
  try {
    duel?.close();
    if(!lib){location.reload();return}
    alternate=practice;
    duel=LastDraw.create(lib,alternate);
    state=duel.read();
    el("hintText").hidden=el("actual").hidden=true;
    el("reveal").textContent="Match reveal";
    el("other").textContent=alternate?"Replay original":"Try the other trade";
    draw();
  } catch(e){failure(e)}
}
el("restart").onclick=()=>{
  if(!alternate&&started&&!score){tries=Math.min(999999,tries+1);started=false;save()}
  start(alternate)
};
el("hint").onclick=()=>{
  el("hintText").textContent=state.targets.length||state.canAttack&&!state.canSwap?
    "Attack the monster you gave away.":"What if your weakest monster became your opponent’s weakest target?";
  el("hintText").hidden=false
};
el("reveal").onclick=()=>{
  const box=el("actual");box.hidden=!box.hidden;
  el("reveal").textContent=box.hidden?"Match reveal":"Hide reveal";
  if(!box.hidden)box.scrollIntoView({block:"nearest"})
};
el("other").onclick=()=>{start(!alternate);window.scrollTo(0,0)};
el("share").onclick=async()=>{
  if(alternate)return;
  if(bridge)bridge.postMessage({action:"share",tries:score});
  else{
    const url=new URL(location.href);url.hash=score?"tries="+score:"";
    try { await navigator.share({title:"The last draw",url:url.href}) } catch {}
  }
};
LastDraw.load().then(core=>{lib=core;start();bridge?.postMessage({action:"ready"})}).catch(failure);
