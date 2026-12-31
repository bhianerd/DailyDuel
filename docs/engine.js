// SPDX-License-Identifier: AGPL-3.0-or-later
// One reconstructed Battle Phase. Codes are internal identifiers, not passcodes.
const LastDraw = (() => {
  const {OcgMessageType:M, OcgResponseType:R, OcgProcessResult:Status,
    SelectIdleCMDAction:Idle, SelectBattleCMDAction:Battle, OcgDuelMode:Mode,
    OcgLocation:Loc, OcgPosition:Pos, OcgQueryFlags:Query} = EDO;
  const cards = new Map([
    [101,"Effect Veiler",0,0,1,0x1021,2n,16],
    [102,"Kinka-byo",400,200,1,0x221,0x4000n,32],
    [103,"Creature Swap",0,0,0,2,0n,0],
    [104,"T.G. Rush Rhino",1600,800,4,0x21,0x4000n,1],
    [105,"Chaos Sorcerer",2300,2000,6,0x2000021,2n,32]
  ].map(([code,name,attack,defense,level,type,race,attribute])=>
    [code,{code,name,attack,defense,level,type,race,attribute,setcodes:[]}]));

  // Only the effects reachable in this puzzle are loaded. The optional revival
  // is declined, and the puzzle does not offer an ignition banish or a second turn.
  const scripts = {
    "c103.lua": `function c103.initial_effect(card)
      local e=Effect.CreateEffect(card)
      e:SetType(0x10) -- activation
      e:SetCode(1002) -- free chain
      e:SetCondition(function(e,tp)
        return Duel.GetFieldGroupCount(tp,4,0)==1 and Duel.GetFieldGroupCount(tp,0,4)>0
      end)
      e:SetOperation(function(e,tp)
        local gift=Duel.GetFieldGroup(tp,4,0):GetFirst()
        local received=Duel.GetFieldCard(1-tp,4,lopezZone)
        if gift and received and Duel.SwapControl(gift,received) then
          for _,c in ipairs({gift,received}) do
            local lock=Effect.CreateEffect(card)
            lock:SetType(1)
            lock:SetCode(14) -- cannot change position
            lock:SetReset(0x40000000 | 0x200) -- end phase
            c:RegisterEffect(lock)
          end
        end
      end)
      card:RegisterEffect(e)
    end`,
    "c104.lua": `function c104.initial_effect(card)
      local bonus=Effect.CreateEffect(card)
      bonus:SetType(1)
      bonus:SetCode(100) -- update attack
      bonus:SetProperty(0x20000)
      bonus:SetRange(4)
      bonus:SetCondition(function(e)
        return Duel.GetAttacker()==e:GetHandler() and (Duel.GetCurrentPhase() & 0x60)~=0
      end)
      bonus:SetValue(400)
      card:RegisterEffect(bonus)
    end`
  };
  const team = {drawCountPerTurn:0,startingDrawCount:0,startingLP:1600};
  function create(lib, alternative=false) {
    let error, prompt, outcome, battle, damage, closed=false;
    const handle=lib.createDuel({
      flags:(Mode.MODE_MR2 | Mode.ATTACK_FIRST_TURN) & ~Mode.FIRST_TURN_DRAW,
      seed:[2012n,3n,25n,10n],team1:team,team2:team,
      cardReader:id=>cards.get(id) ?? null,
      scriptReader:file=>scripts[file] ?? (/^c(0|101|102|105)\.lua$/.test(file)
        ? "function "+file.split(".")[0]+".initial_effect(c) end" : null),
      errorHandler:(_,message)=>{error=Error(message)}
    });
    if(!handle) throw Error("Could not start EDOPro");
    function close(){if(!closed)lib.destroyDuel(handle);closed=true}
    function check(){if(error)throw error;if(closed)throw Error("Duel closed")}
    function add(code,player,location,sequence){
      lib.duelNewCard(handle,{code,team:player,controller:player,duelist:0,location,sequence,position:Pos.FACEUP_ATTACK})
    }
    function answer(response){lib.duelSetResponse(handle,response)}
    function advance(response) {
      check();
      if(response)answer(response);
      // A single command may produce several automatic chain/placement prompts.
      // The step limit is a fault guard, never a timer or network poll.
      for(let step=0;step<512;step++){
        const status=lib.duelProcess(handle);
        const messages=lib.duelGetMessage(handle);
        check();
        for(const msg of messages){
          if(msg.type===M.RETRY)throw Error("Illegal duel response");
          if(msg.type===M.BATTLE)battle=msg;
          if(msg.type===M.DAMAGE)damage=msg;
          if(msg.type===M.WIN)outcome=msg.player;
        }
        if(outcome!==undefined || status===Status.END){prompt=null;return}
        if(status!==Status.WAITING)continue;
        prompt=messages.at(-1);
        switch(prompt?.type){
          case M.SELECT_PLACE:{
            const loc=(prompt.field_mask & 31)===31 ? Loc.SZONE : Loc.MZONE;
            const shift=loc===Loc.SZONE?8:0;
            const sequence=[2,1,3,0,4].find(i=>!(prompt.field_mask & (1<<(i+shift))));
            if(sequence===undefined)throw Error("No legal zone");
            answer({type:R.SELECT_PLACE,places:[{player:prompt.player,location:loc,sequence}]});
            break;
          }
          case M.SELECT_CHAIN:
            if(prompt.forced)throw Error("Unexpected forced chain");
            answer({type:R.SELECT_CHAIN,index:null});break;
          case M.SELECT_IDLECMD:case M.SELECT_CARD:case M.SELECT_BATTLECMD:
            if(prompt.player!==0)throw Error("Unexpected rival input");
            return;
          default:throw Error("Unexpected engine prompt "+prompt?.type);
        }
      }
      throw Error("Puzzle exceeded its command limit");
    }
    function query(controller,location){
      return lib.duelQueryLocation(handle,{controller,location,flags:Query.CODE}).map(c=>c?.code||0)
    }
    function read(){
      check();
      const row=player=>query(player,Loc.MZONE).slice(0,5);
      const finished=outcome!==undefined||!!damage;
      return {hand:query(0,Loc.HAND),you:row(0),opponent:row(1),
        summons:prompt?.summons?.map(c=>c.code)??[],
        canSwap:!!prompt?.activates?.some(c=>c.code===103),
        canAttack:!finished&&!!prompt?.to_bp&&row(0).some(Boolean),
        targets:prompt?.selects?.map(c=>c.code)??[],
        finished,won:outcome===0,damage:damage?.amount??0,damaged:damage?.player,
        attack:battle?.card.attack,defending:battle?.target?.attack};
    }
    function play(action,code){
      const state=read();
      if(state.finished)throw Error("Turn is over");
      if(action==="summon"&&state.summons.includes(code)){
        advance({type:R.SELECT_IDLECMD,action:Idle.SELECT_SUMMON,index:state.summons.indexOf(code)});
      }else if(action==="swap"&&state.canSwap){
        advance({type:R.SELECT_IDLECMD,action:Idle.SELECT_ACTIVATE,index:prompt.activates.findIndex(c=>c.code===103)});
      }else if(action==="attack"&&state.canAttack){
        advance({type:R.SELECT_IDLECMD,action:Idle.TO_BP,index:null});
        if(prompt?.type!==M.SELECT_BATTLECMD||prompt.attacks.length!==1)throw Error("No attacker");
        advance({type:R.SELECT_BATTLECMD,action:Battle.SELECT_BATTLE,index:0});
      }else if(action==="target"&&state.targets.includes(code)){
        advance({type:R.SELECT_CARD,indicies:[state.targets.indexOf(code)]});
      }else throw Error("Not a legal puzzle move");
      return read();
    }
    try{
      if(!lib.loadScript(handle,"position.lua",alternative?"lopezZone=3":"lopezZone=1"))throw Error("Position setup failed");
      for(const code of [101,102,103])add(code,0,Loc.HAND,0);
      add(104,1,Loc.MZONE,1);add(105,1,Loc.MZONE,3);
      lib.startDuel(handle);advance();
      return {read,play,close};
    }catch(e){close();throw e}
  }
  return {cards,create,load:()=>EDO.default({sync:true})};
})();
