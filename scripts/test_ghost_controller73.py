"""Exercise real staged Lua core: release commit, interruptions and repeat inputs."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import json
P=Path(__file__).resolve().parents[1]
s=(P/'work/feedback73/package/mod/action/script/c0000.hks').read_text('utf8')
core=s[s.index('CupheadController = {}'):s.index('-- Cuphead revision 9.3.')]
lua=LuaRuntime();lua.execute(core)
count=lua.execute('''
local n=0
local function check(v,msg) assert(v,msg);n=n+1 end
local function setup()
 local events={};local io=setmetatable({}, {__index=function(_,key)
  return function(...) events[#events+1]={key,...};if key=='ghostEmit' then return not ioReject end end
 end})
 local c=CupheadController.new(io,{{effect=1,ex_effect=2,interval=.1}})
 local input={enabled=true,alive=true,ghostSuper=true,mugman=false}
 c:step(.016,input);c.energy=75
 return c,input,events
end
for _,mug in ipairs({false,true}) do
 local c,i,e=setup();i.mugman=mug;i.super=true;c:step(.016,i)
 check(c.energy==75,'no early card spend');check(c.ghostCast~=nil,'cast starts')
 for j=1,5 do c:step(.1,i) end
 check(c.energy==75,'waiting preserves cards')
 i.ghostReady=true;c:step(.016,i)
 check(c.energy==0,'release spends exactly five');check(c.ghostCast.committed,'commit flag')
 local emissions=0
 for _,v in ipairs(e) do if v[1]=='ghostEmit' then emissions=emissions+1;check(v[2]==mug,'variant') end end
 check(emissions==1,'one ghost only')
 for j=1,30 do c:step(.1,i) end
 emissions=0;for _,v in ipairs(e) do if v[1]=='ghostEmit' then emissions=emissions+1 end end
 check(emissions==1,'held super and marker cannot repeat');check(c.ghostCast==nil,'cast releases control')
end
for _,delay in ipairs({0,.2,.5}) do
 local c,i,e=setup();i.super=true;c:step(.016,i)
 for j=1,math.floor(delay/.1) do c:step(.1,i) end
 i.blocked=true;i.ghostReady=true;c:step(.016,i)
 check(c.energy==75,'interruption preserves five cards');check(c.ghostCast==nil,'interruption cancels')
 for _,v in ipairs(e) do check(v[1]~='ghostEmit','blocked frame never emits') end
end
do
 local c,i,e=setup();i.super=true;c:step(.016,i)
 for j=1,25 do c:step(.1,i) end
 check(c.energy==75,'missing animation preserves cards');check(c.ghostCast==nil,'missing marker times out')
end
do
 local c,i,e=setup();i.super=true;c:step(.016,i);ioReject=true;i.ghostReady=true;c:step(.016,i);ioReject=false
 check(c.energy==75,'emitter rejection preserves cards');check(c.ghostCast==nil,'rejected emission cancels')
end
do
 local c,i,e=setup();c.energy=74;i.super=true;c:step(.016,i)
 check(c.ghostCast==nil,'requires five cards');check(c.energy==74,'insufficient energy unchanged')
end
return n
''')
(P/'reports/ghost-controller73.json').write_text(json.dumps({'checks':count,'passed':True,'scope':'staged real Lua core with mocked engine callbacks','game_tested':False},indent=2),'utf8')
print('GHOST_CONTROLLER73_CHECKS',count)
