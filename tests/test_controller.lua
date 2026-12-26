local tests=0
local function check(value,message) assert(value,message); tests=tests+1 end
local records={}
local io={}
for _,name in ipairs({'cancel','hud','hide','parryStart','parrySuccess','parryEnd','dashStart','dashTick','dashEnd','superStart','exStart','actionFailed','hover','emit','aim','denied','chargeCue'}) do
    io[name]=function(...) records[#records+1]={name,...} end
end
local ammo={}
for i=1,9 do ammo[i]={name=i==5 and 'Charge' or 'Peashooter',interval=.08,effect=9901000+i-1,ex_effect=9901100+i-1} end
local function fresh()
    records={}
    local s=CupheadController.new(io,ammo)
    s:step(.016,{enabled=true,alive=true})
    return s
end
local function step(s,buttons,dt)
    buttons=buttons or {};buttons.enabled=buttons.enabled~=false;buttons.alive=buttons.alive~=false
    if buttons.dashReady==nil then buttons.dashReady=true end
    s:step(dt or .016,buttons)
end
local function count(name)
    local n=0;for _,r in ipairs(records) do if r[1]==name then n=n+1 end end;return n
end
local s=fresh();step(s,{ex=true});check(s.energy==0 and count('emit')==0,'empty EX must not fire')
s=fresh();s:gain(14);check(s:cards()==0,'partial card is not spendable');step(s,{super=true});check(s.energy==14,'incomplete super is not spent')
s:gain(200);check(s.energy==75 and s:cards()==5,'cap at 5 cards')
s=fresh();s:gain(75);step(s,{ex=true});check(s.energy==75 and count('emit')==0,'EX reserves a card without spending before firing')
for i=1,20 do step(s,{ex=true}) end
check(count('emit')==0 and count('exStart')==1,'EX waits for actual animation marker')
step(s,{ex=true,exReady=true})
check(count('emit')==1 and s.energy==60,'EX spends at the actual release marker')
for i=1,120 do step(s,{ex=true}) end
check(s.energy==60 and count('emit')==1,'holding EX cannot retrigger')
step(s,{});step(s,{ex=true});for i=1,25 do step(s,{ex=true,exReady=i>20}) end;check(s.energy==45 and count('emit')==2,'release then press allows another EX')
s=fresh();s:gain(75);step(s,{ex=true,super=true});check(s.energy==0 and count('superStart')==1 and count('emit')==0,'super wins simultaneous inputs')
for i=1,140 do step(s,{super=true,superReady=i>30,fire=true,hit=true}) end
check(s.energy==0,'super cannot self-charge during beam')
for i=1,60 do step(s,{super=true,superReady=true}) end
check(count('superStart')==1,'super cannot retrigger while held')
s=fresh();s:gain(75);step(s,{super=true})
local firstBeam=nil;local lastBeam=nil
for frame=1,800 do
    local before=count('emit');step(s,{super=true,superReady=frame>=50},.01)
    if count('emit')>before then firstBeam=firstBeam or frame*.01;lastBeam=frame*.01 end
end
check(firstBeam>=.50 and firstBeam<=.51,'super starts at actual prone animation marker')
check(lastBeam-firstBeam>=7.08 and lastBeam-firstBeam<=7.2,'beam lasts three times the previous 2.4 seconds')
check(s.super<0 and count('superStart')==1,'extended super ends without repeated card spending')
s=fresh();s:gain(75);step(s,{super=true});for i=1,100 do step(s,{}) end
check(count('emit')==0 and s.energy==75 and s.super<0,'missing animation cancels and refunds five cards')
s=fresh();s:gain(15);step(s,{ex=true});for i=1,70 do step(s,{}) end
check(count('emit')==0 and s.energy==15 and not s.exActive,'missing EX animation cancels and refunds one card')
s=fresh();s:gain(75);step(s,{super=true});step(s,{superReady=true});local emitted=count('emit')
for i=1,20 do step(s,{}) end
check(count('emit')==emitted and s.super<0,'interrupted animation never fires an upright beam')
s=fresh();s:gain(75);step(s,{super=true});step(s,{blocked=true});check(s.super<0 and s.energy==0,'interrupted super consumes once and stops')
s=fresh();s:gain(35);step(s,{alive=false});check(s.energy==0 and not s.enabled,'death resets energy')
step(s,{alive=true});check(s.energy==0,'respawn starts empty')
s=fresh();step(s,{air=true,parry=true});step(s,{air=true,pink=true});check(s.energy==15 and count('parrySuccess')==1,'air pink parry grants one card')
for i=1,30 do step(s,{air=true,pink=true}) end
check(s.energy==15,'lingering contact cannot repeatedly grant energy')
s=fresh();step(s,{air=true,pink=true});step(s,{air=true,pink=true,parry=true});check(s.energy==0,'late press does not parry past contact')
s=fresh();step(s,{air=true,parry=true});step(s,{air=true,pink=true,hit=true,hitEnergy=3,debugEnergy=true})
check(s.energy==33 and count('parrySuccess')==1,'parry success preserves simultaneous hit and debug energy')
s=fresh();s:gain(73);step(s,{air=true,parry=true});step(s,{air=true,pink=true,hit=true,hitEnergy=3})
check(s.energy==75 and count('parrySuccess')==1,'combined energy sources still cap at five cards')
s=fresh();step(s,{jump=true});step(s,{pink=true});check(s.energy==0,'ground contact cannot parry')
s=fresh();step(s,{air=true,parry=true});for i=1,30 do step(s,{air=true}) end;step(s,{air=true,pink=true});check(s.energy==15,'contact after old 0.30s window still parries')
s=fresh();step(s,{air=true,parry=true});for i=1,45 do step(s,{air=true}) end;step(s,{air=true,pink=true});check(s.energy==0,'expired 0.65s window cannot parry')
s=fresh();step(s,{air=true,dash=true});for i=1,40 do step(s,{air=true}) end;step(s,{air=true,dash=true});check(count('dashStart')==1,'one dash per airtime')
step(s,{});step(s,{air=true,dash=true});check(count('dashStart')==2,'landing restores air dash')
s=fresh();step(s,{selected=3});check(s.selected==3,'equipped weapon selects ammo');step(s,{cycle=true});check(s.selected==3,'raw switch key cannot desync ammo from equipment')
s=fresh();s.selected=5;for i=1,60 do step(s,{fire=true}) end;check(count('emit')==0,'charge waits for release');step(s,{})
check(count('emit')==1 and s.charge==0,'full charge releases exactly once')
s=fresh();step(s,{parry=true});check(count('parryStart')==1,'ground parry starts jump and spin immediately')
for i=1,50 do step(s,{air=true,parry=true}) end;check(count('parryStart')==1 and count('parryEnd')==1,'held air parry completes once')
s=fresh();step(s,{fire=true});check(count('emit')==0,'first shot waits for gun pose')
for i=1,6 do step(s,{fire=true}) end;check(count('emit')==1,'raised hand fires')
step(s,{blocked=true});local n=count('emit');for i=1,10 do step(s,{blocked=true,fire=true}) end;check(count('emit')==n,'damage blocks firing')
s=fresh();for i=1,120 do step(s,{fire=true}) end;check(s.energy==0,'missed shots do not generate energy')
s=fresh();for i=1,15 do step(s,{hit=true}) end;check(s.energy==15 and s:cards()==1,'15 hit receipts yield one card')
s=fresh();step(s,{debugEnergy=true});check(s.energy==15,'debug adds one card');for i=1,10 do step(s,{debugEnergy=true}) end;check(s.energy==75,'debug respects cap')
s=fresh();s.selected=5;for i=1,12 do step(s,{fire=true}) end;step(s,{})
local quickShot=nil;for _,r in ipairs(records) do if r[1]=='emit' then quickShot=r[2] end end
check(count('emit')==1 and quickShot==ammo[5].effect,'quick release uses the small Charge shot')
s=fresh();s.selected=5;for i=1,60 do step(s,{fire=true}) end;step(s,{selected=6})
check(s.charge==0 and count('emit')==0,'changing weapon cancels stored charge')
s=fresh();s.selected=5;for i=1,60 do step(s,{fire=true}) end;step(s,{dash=true})
check(s.charge==0 and count('emit')==0,'dash cancels charge without firing')
s=fresh();s.selected=5;for i=1,600 do step(s,{fire=true}) end
check(s.chargeSignaled==true and count('chargeCue')==2 and count('emit')==0,'long charge has one small-sphere transition and one ready transition')
local starts,ready=0,0
for _,r in ipairs(records) do if r[1]=='chargeCue' then
 if r[2]=='charging' then starts=starts+1 elseif r[2]==true then ready=ready+1 end
end end
check(starts==1 and ready==1,'small sphere starts before full cue, neither repeats during long hold')
step(s,{aimAvailable=false});check(count('emit')==0 and s.charge>.85,'release waits through unavailable pose')
step(s,{aimAvailable=true});check(count('emit')==1 and not s.chargeSignaled,'stored release fires after aim recovers and clears glow')
local lastShot=nil;for _,r in ipairs(records) do if r[1]=='emit' then lastShot=r[2] end end
check(lastShot==9901200,'delayed release retains full charge damage')
s=fresh();for i=1,10 do step(s,{fire=true}) end;local firedBefore=count('emit')
for i=1,40 do step(s,{fire=true,aimAvailable=false}) end
check(count('emit')==firedBefore,'all ordinary weapons wait when pose is unavailable')
s=fresh();s.selected=5;for i=1,65 do step(s,{fire=true}) end;step(s,{parry=true})
check(s.charge==0 and not s.chargeSignaled and count('emit')==0,'parry cancels ready charge and cue')

-- EX transactions: six weapons, partial progress, and damage at release frame.
for weapon=1,6 do
    s=fresh();s.selected=weapon;s:gain(37)
    step(s,{ex=true});check(s.energy==37,'EX windup keeps complete and partial cards')
    step(s,{blocked=true,exReady=true});check(s.energy==37 and count('emit')==0,'interrupt wins over release marker')
    step(s,{});step(s,{ex=true});step(s,{exReady=true})
    check(s.energy==22 and count('emit')==1,'successful release spends exactly one card')
    step(s,{blocked=true});check(s.energy==22,'post-release hit does not refund a fired EX')
end
s=fresh();for i=1,40 do step(s,{hit=true,hitEnergy=4*15/160}) end
check(s:cards()==1,'forty original 4-damage peashooter hits yield one card')
s=fresh();step(s,{hit=true,hitEnergy=46*15/160});check(s:cards()==0,'full charge yields proportional partial energy')
s:gain(75);step(s,{ex=true});for i=1,70 do step(s,{}) end
check(s.energy==75,'expired EX has no duplicate refund')
for _,fps in ipairs({30,60,100}) do
 s=fresh();s:gain(75);step(s,{super=true},1/fps)
 for frame=1,math.ceil(8*fps) do step(s,{superReady=true},1/fps) end
 check(count('emit')==72,'super has exactly 72 budgeted pulses at '..fps..' fps')
end
print('CONTROLLER_TESTS_OK '..tests)
return tests
