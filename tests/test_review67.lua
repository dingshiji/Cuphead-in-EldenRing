local n=0
local function check(v,msg) assert(v,msg);n=n+1 end
local values={0,0,0,0};local snap='shelter13/charge1';local bosses={[0]='904720002'}
local win=false;local logs={};local commandCount=0
local api={keys=function()return {unpack(values)}end,level=function()return 13 end,multiplier=function()return 4 end,
 command=function()commandCount=commandCount+1 end,snapshot=function()return snap end,bosses=function()return bosses end,
 victory=function()return win end,log=function(t,k,d,s,b)logs[#logs+1]={kind=k,detail=d,snapshot=s,boss=b}end}
local c=CupheadReview64.new(api)
local function step()c:step(.11,true,true,false,false,4)end
step();values[4]=1;step();check(commandCount==1,'F4 dispatched')
c:shot(9901200)
check(c.lastEmissions[0].snapshot=='shelter13/charge1','request alone cannot invent an applied multiplier')
snap='shelter13/charge1.25';c:shot(9901200)
check(c.lastEmissions[0].snapshot==snap,'emission samples changed value between polls')
step()
-- Native victory applies reward before the next HKS poll. Freeze pre-reward state.
snap='shelter14/charge1.25';bosses={};win=true;step()
local victory,last,ending
for _,v in ipairs(logs)do
 if v.kind=='victory_settings' then victory=v end
 if v.kind=='last_emission' then last=v end
 if v.kind=='fight_end' then ending=v end
end
check(victory and victory.snapshot=='shelter13/charge1.25','victory excludes automatic Boss reward')
check(last and last.snapshot=='shelter13/charge1.25','last release records its own actual snapshot')
check(ending and ending.detail=='native_victory','only native victory confirms win')
check(ending.snapshot==victory.snapshot,'result uses battle settings, not post-victory reward')
for i=1,10 do step() end
local count=0;for _,v in ipairs(logs)do if v.kind=='victory_settings'then count=count+1 end end
check(count==1,'victory receipt does not duplicate result')
-- New controller simulates reload: old key counters cannot replay requests.
local reloaded=CupheadReview64.new(api);reloaded:step(.11,true,true,false,false,4)
check(commandCount==1,'reload never repeats previously handled F4')
return n
