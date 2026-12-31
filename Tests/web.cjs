const fs=require("node:fs"),assert=require("node:assert/strict"),path=require("node:path");
const root=path.join(__dirname,"../docs");
const src=["vendor/core.js","engine.js"].map(file=>fs.readFileSync(path.join(root,file),"utf8")).join("\n");
const game=new Function(src+";return LastDraw")();
(async()=>{
  const lib=await game.load();
  for(const alternate of [false,true])for(const gift of [101,102]){
    const duel=game.create(lib,alternate);
    assert.deepEqual(duel.read().summons,[101,102]);
    assert.throws(()=>duel.play("swap"));
    assert(duel.play("summon",gift).canSwap);
    assert.throws(()=>duel.play("summon",gift));
    const board=duel.play("swap");
    assert(board.you.includes(alternate?105:104));
    assert(board.opponent.includes(gift));
    assert.throws(()=>duel.play("swap"));
    assert(duel.play("attack").targets.includes(gift));
    const result=duel.play("target",gift);
    assert(result.won);
    assert.equal(result.damage,(alternate?2300:2000)-(gift===101?0:400));
    assert.throws(()=>duel.play("attack"));
    duel.close();
    console.log(gift,alternate,result.damage);
  }
  for(const swap of [true,false]){
    const duel=game.create(lib);
    duel.play("summon",101);
    if(swap)duel.play("swap");
    duel.play("attack");
    const loss=duel.play("target",105);
    assert(loss.finished&&!loss.won);
    assert.equal(loss.damaged,0);
    assert.equal(loss.damage,swap?300:2300);
    duel.close();
  }
  console.log("EDOPro verified four wins and two losses");
})().catch(e=>{console.error(e);process.exitCode=1})
