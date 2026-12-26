local checks=0
local function check(v,msg) assert(v,msg);checks=checks+1 end
for _,fps in ipairs({30,60,120}) do
 local dt=1/fps
 local events={}
 local io=setmetatable({}, {__index=function(_,name) return function(...) events[#events+1]={name,...} end end})
 local function count(name) local n=0;for _,e in ipairs(events) do if e[1]==name then n=n+1 end end;return n end
 local function fresh()
  events={};local c=CupheadController.new(io,{{name='Peashooter',interval=.1,effect=1,ex_effect=2}})
  c:step(dt,{enabled=true,alive=true});return c
 end
 local function step(c,i) i=i or {};i.enabled=i.enabled~=false;i.alive=i.alive~=false;c:step(dt,i) end
 local c=fresh();step(c,{air=true,dash=true})
 for i=1,math.ceil(.2*fps) do step(c,{air=true,fire=true,dashReady=false}) end
 check(c.dash==.32 and not c.dashStarted,'entry delay must not consume motion duration')
 check(count('emit')==0,'transition cannot shoot')
 step(c,{air=true,dashReady=true})
 check(c.dashStarted and c.dash==.32,'confirmed clip starts a fresh dash duration')
 local elapsed=0
 while c.dash>0 do step(c,{air=true,dashReady=true});elapsed=elapsed+dt end
 check(elapsed>=.32-1e-6 and elapsed<.32+dt+1e-6,'dash duration measured from confirmed clip')
 check(count('dashEnd')==1,'dash ends exactly once')
 step(c,{air=true,dash=true});check(count('dashStart')==1,'second air dash is unavailable')
 step(c,{});step(c,{air=true,dash=true})
 check(count('dashStart')==2,'landing restores one dash')
 c=fresh();step(c,{air=true,dash=true})
 for i=1,math.ceil(.7*fps) do step(c,{air=true}) end
 check(c.dash==0 and count('actionFailed')==1 and count('dashEnd')==1,'missing clip times out without movement lock')
 c=fresh();step(c,{air=true,dash=true});step(c,{air=true,dashReady=true})
 for i=1,math.ceil(.12*fps) do step(c,{air=true,dashReady=false}) end
 check(c.dash==0 and count('dashEnd')==1,'unexpected clip loss releases movement')
 c=fresh();c:gain(37);step(c,{air=true,dash=true});step(c,{air=true,blocked=true,dashReady=true})
 check(c.dash==0 and not c.dashStarted and c.energy==37,'damage wins over confirmation and preserves cards')
 step(c,{air=true,fire=true,dashReady=true,blocked=true})
 check(count('emit')==0,'damage cannot resume old shooting or dash')
 c=fresh();step(c,{air=true,dash=true});step(c,{enabled=false})
 check(c.dash==0 and not c.enabled and not c.dashStarted,'mode exit cancels a queued dash')
end
print('DASH_TIMING37_OK '..checks)
return checks
