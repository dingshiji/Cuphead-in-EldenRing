function TestFlight60()
 local n=0
 local function check(v,m) assert(v,m);n=n+1 end
 for _,fps in ipairs({30,60,120}) do
  local f
  local t={energy=75,smoke=0,motions=0,shots={},left=false}
  f=CupheadFlightController.new({enter=function() end,log=function() end,
   leave=function() check(not f.active,'exit must release gesture ownership before native fall callback');t.left=true end,
   energy=function() return t.energy end,addEnergy=function(x) t.energy=t.energy+x end,
   hud=function() end,visual=function() end,speed=function() end,
   motion=function(g) t.gesture=g;t.motions=t.motions+1 end,
   emit=function(id) table.insert(t.shots,id) end,smoke=function() t.smoke=t.smoke+1 end,
   shrinkGuard=function() end,superGuard=function() end,superVisual=function() end})
  local function tick(input,count)
   for _=1,(count or 1) do
    local i={enabled=true,alive=true,ready=true,grounded=false,move=0,angle=0}
    for k,v in pairs(input or {}) do i[k]=v end
    f:step(1/fps,i)
   end
  end
  f:toggle(true);tick({},fps)
  tick({shrink=true},fps);check(t.smoke==1,'one puff on shrink, not every held frame')
  tick({},fps);check(t.smoke==2,'one puff when returning to full size')
  -- Reproduce 22.5 degree sector-border noise while a lock-on camera tracks.
  tick({move=1,angle=21});local moves=t.motions
  for k=1,60 do tick({move=1,angle=k%2==0 and 24 or 21}) end
  check(t.motions==moves,'small lock-on yaw noise cannot restart neighbouring clips')
  tick({move=1,angle=35});check(t.motions==moves+1,'intentional direction change still works')
  tick({},fps);t.shots={};t.energy=75
  tick({ex=true});while #t.shots==0 do tick({}) end
  check(t.shots[1]==9900611,'committed full-size bomb emitted')
  tick({shrink=true,fire=true,ex=true,super=true,cycle=true},fps)
  for k=2,#t.shots do check(t.shots[k]==9900601,'mini cannot emit pending bomb wave or any other attack') end
  check(t.energy==60,'mini cannot spend another card')
  f:stop('native item requested');check(t.left and not f.active,'stop finishes inactive')
 end
 return n
end
