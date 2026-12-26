function TestCards59()
 local checks=0
 local function check(v,m) assert(v,m);checks=checks+1 end
 local function gauge()
  local count=0;local percent=nil
  for id=9907000,9907099 do if effects[id] then count=count+1;percent=id-9907000 end end
  check(count==1,'one progress marker')
  return percent
 end
 local function row(n)
  local result={}
  for _,id in ipairs(hudOrder) do
   if id>=9902000 and id<=9902009 and effects[id] then result[#result+1]=id end
  end
  check(#result==5,'five visible card slots')
  for slot=0,4 do check(result[slot+1]==9902000+2*slot+(slot<n and 1 or 0),'left-filled row / rightmost spending') end
 end
 pressed={};riding53=false;hp=100;damaged=false;falling=false;interactionNode46=nil
 effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
 for n=0,5 do
  TestCardState59(n*15);TestCardRefresh59();row(n);check(gauge()==0,'whole card wraps to empty')
 end
 for n=5,0,-1 do TestCardState59(n*15);TestCardRefresh59();row(n) end
 for n=0,4 do
  TestCardState59(n*15+7.5);TestCardRefresh59();check(gauge()==50,'half-card gauge');row(n)
  effects[9907111]=true;Update()
  local energy,cards=TestCardState59()
  check(cards==n+1 and math.abs(energy-math.min(75,n*15+22.5))<.00001,'one committed flask awards one card')
  check(gauge()==(n==4 and 0 or 50),'flask retains partial unless capped');row(n+1)
  for i=1,10 do Update() end
  check(TestCardState59()==energy,'receipt consumed exactly once')
 end
 for n=0,5 do
  TestCardState59(math.min(75,n*15+11));TestCardRefresh59()
  effects[9907110]=true;interactionNode46='BonfireLoop';Update()
  check(TestCardState59()==n*15,'rest keeps cards and clears only progress');check(gauge()==0,'rest blue empty');row(n)
  effects[9907110]=true;Update();check(TestCardState59()==n*15,'rest idempotent')
  interactionNode46=nil;Update()
 end
 TestCardState59(19.5);TestCardRefresh59()
 for _,v in ipairs({0,5,40,80,1000,0,99999,0}) do fp=v;Update() end
 check(TestCardState59()==19.5,'FP changes never earn cards');check(gauge()==30,'display independent of old FP values')
 pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={};Update()
 check(TestCardState59()==19.5,'item press / interrupted drink cannot add cards')
 -- EX only spends after its real animation receipt; missing it is cancellation.
 lastEvent='W_Idle';animationTime=0;allowMarkers=false;pressed={[ACTION_ARM_R2]=true};Update();pressed={}
 for i=1,100 do Update() end
 check(TestCardState59()==19.5,'cancelled EX preserves full card and partial')
 allowMarkers=true;lastEvent='W_Idle';pressed={[ACTION_ARM_R2]=true};Update();pressed={}
 for i=1,70 do Update() end
 check(math.abs(TestCardState59()-4.5)<.00001,'confirmed EX spends one');row(0);check(gauge()==30,'EX preserves partial')
 -- Flight has an early-return path; it must publish the same gauge and cards.
 TestCardState59(37.5);effects[49501]=true;lastEvent='W_Idle';Update()
 local _,_,flight=TestCardState59();check(flight,'plane entered')
 check(gauge()==50,'plane progress publishes');row(2)
 TestCardState59(60);Update();check(gauge()==0,'plane full cards wrap');row(4)
 effects[9907111]=true;Update();check(TestCardState59()==75,'plane receipt cap');row(5)
 return checks
end
