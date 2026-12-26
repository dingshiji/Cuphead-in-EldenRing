function TestFlight53()
 local checks=0
 local function check(v,m) assert(v,m);checks=checks+1 end
 for _,fps in ipairs({30,60,120}) do
  local t={energy=75,shots={},guard=false,guards=0,scale=1,mini=false,super=false}
  local f=CupheadFlightController.new({enter=function() end,leave=function() t.mini=false end,log=function() end,
   energy=function() return t.energy end,addEnergy=function(n) t.energy=math.max(0,math.min(75,t.energy+n)) end,
   hud=function() end,visual=function(x) t.mini=x end,motion=function(g) t.gesture=g end,
   speed=function(s) t.scale=s end,emit=function(id) t.shots[#t.shots+1]=id end,
   shrinkGuard=function(x) t.guard=x;if x then t.guards=t.guards+1 end end,
   superGuard=function(x) t.super=x end,superVisual=function() end})
  local function tick(i,seconds)
   for k=1,math.ceil((seconds or 1/fps)*fps) do
    local data={enabled=true,alive=true,ready=true,grounded=false,move=0,angle=0}
    for key,v in pairs(i or {}) do data[key]=v end
    f:step(1/fps,data)
   end
  end
  f:toggle(true);tick({},1)
  tick({shrink=true});check(t.mini and t.guard and t.guards==1,'B enters mini and opens one protection window')
  check(math.abs(t.scale-720/520)<1e-7,'mini accelerates')
  tick({shrink=true,fire=true},.4);check(t.mini and not t.guard,'held B is not permanent invulnerability')
  check(t.shots[#t.shots]==9900601,'mini stone shots remain available')
  tick({});tick({shrink=true});check(t.guards==1,'tap spam cannot reopen protected window')
  tick({shrink=true},1);check(t.guards==1,'held B does not retrigger after cooldown')
  tick({});check(not t.mini and t.scale==1,'release restores normal size and speed')
  tick({shrink=true});check(t.guards==2,'new B press after cooldown opens one window')
  f:stop('test');f:toggle(true);tick({shrink=true});check(t.guards==2,'item toggle cannot reset cooldown')
  tick({},1);t.energy=15;t.shots={};tick({ex=true});tick({},.8)
  check(t.energy==0 and #t.shots==2 and t.shots[1]==9900611 and t.shots[2]==9900612,'one-card small-bomb EX from gun mode')
  for _,cancel in ipairs({'damaged','menu','shrink'}) do
   tick({},1);t.energy=15;t.shots={};tick({ex=true});tick({[cancel]=true});tick({},1)
   check(t.energy==15 and #t.shots==0,'interrupted EX does not consume cards: '..cancel)
  end
  t.energy=0;tick({parry=true,pink=true},1);check(t.energy==0,'aircraft parry removed, cannot harvest pink contact')
  tick({});tick({cycle=true},.5);check(f.weapon==2,'held LB switches exactly once')
  tick({});tick({cycle=true});check(f.weapon==1,'second LB returns to gun')
  t.energy=75;t.shots={};tick({super=true});check(t.energy==0 and t.super,'five-card bomb super')
  tick({shrink=true},1);check(not t.mini,'cannot enter mini during super')
  tick({},4);check(not t.super,'super guard released after explosion')
  tick({shrink=true});f:stop('exit');check(not t.guard and not t.mini and t.scale==1,'all mini state cleaned on exit')
  f:toggle(true);tick({},1);tick({shrink=true});tick({mounted=true})
  check(not f.active and not t.guard,'mount interrupts aircraft safely')
 end
 return checks
end
