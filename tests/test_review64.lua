local tests=0
local function check(v,msg) assert(v,msg);tests=tests+1 end
local keys={0,0,0,0};local commands={};local logs={};local bosses={[0]=903400};local snap='levels-4';local level=4;local mult=4
local api={keys=function() return {unpack(keys)} end,command=function(id)commands[#commands+1]=id end,
    level=function()return level end,multiplier=function()return mult end,
    snapshot=function()return snap end,bosses=function()return bosses end,
    log=function(t,k,d,s,b)logs[#logs+1]={kind=k,detail=d,snapshot=s,bosses=b}end}
local c=CupheadReview64.new(api)
local function step(busy,plane,weapon,alive) c:step(.11,true,alive~=false,busy or false,plane or false,weapon or 1) end
step();check(#commands==0,'initial counters do not replay');check(logs[#logs].kind=='fight_start','native boss starts recording')
c:shot(9901000);c:shot(9901000);snap='levels-5';step()
local found=false
for _,r in ipairs(logs) do if r.kind=='attacks' then found=r.detail=='9901000=2' and r.snapshot=='levels-4' end end
check(found,'shots flushed using the settings active when fired')
keys[2]=1;step();check(commands[1]==9970021,'F2 shelter increase command')
for i=1,8 do step() end;check(#commands==1,'holding key never repeats')
keys[4]=1;step(false,false,6);check(commands[2]==9970041,'F4 adjusts selected Chaser normal only')
for i=1,5 do step() end
keys[3]=1;step(false,true,1);check(#commands==2,'plane ignores ground weapon tuning')
step(false,false,1);check(#commands==2,'plane input never replays after return')
for i=1,5 do step() end
keys[1]=1;step(true);step();check(#commands==2,'dialogue input never replays')
keys[1]=2;level=0;step();check(#commands==2,'shelter minimum guarded')
for i=1,5 do step() end
level=32;keys[2]=2;step();check(#commands==2,'shelter maximum guarded')
for i=1,5 do step() end
mult=20;keys[4]=2;step();check(#commands==2,'normal multiplier maximum guarded')
bosses={};step();check(logs[#logs].kind=='fight_end','bar disappearance closes fight without inventing a win')
bosses={[0]=10,[1]=11};step();c:shot(5);step(false,false,1,false)
check(logs[#logs].kind=='fight_end' and logs[#logs].detail=='player_dead','death closes encounters')
return tests
