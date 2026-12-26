function TestRepair64()
 local n=0
 local function check(v,m) assert(v,m);n=n+1 end
 for _,fps in ipairs({30,60,120}) do
  frameDt=1/fps;interactionNode46=nil;pendingEvent46=false;pressed={};falling=false;hp=100;mounted53=false
  variables.MoveAngle=0;variables.MoveSpeedLevel=0;variables.IsLockon=false
  effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
  effects[49501]=true;Update()
  for k=1,fps do effects[9900510]=true;Update() end
  check(effects[9900501],'entered plane')
  pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={}
  local _,_,active=TestCardState59();check(not active,'plane releases ownership before native item')
  lastEvent='W_ItemDrinkStart_Upper';effects[49501]=true;Update()
  check(lastEvent=='W_Jump_N','committed plane exit starts the native jump')
  check(not effects[9900501] and not effects[9900510],'exit clears plane model and gravity markers')
  lastEvent='W_Fall';for k=1,fps*2 do Update() end
  check(lastEvent~='W_Jump_N','exit jump is not restarted')
  effects[9970001]=true;effects[9970002]=true;TestCardState59(75)
  pressed={[ACTION_ARM_L2]=true};Update()
  local e=TestCardState59();check(e==0 and effects[9970000],'new super commits five cards and protection')
  for k=1,10 do Update() end
  check(TestCardState59()==0,'held LT does not consume another super')
  pressed={};Update();effects[9970000]=nil;TestCardState59(60)
  pressed={[ACTION_ARM_L2]=true};Update();check(not effects[9970000] and TestCardState59()==60,'four cards cannot activate new super')
  pressed={};Update();TestCardState59(75);interactionNode46='Talk';pendingEvent46=true
  pressed={[ACTION_ARM_L2]=true};Update();check(not effects[9970000] and TestCardState59()==75,'native interaction prevents new super and card cost')
  pressed={};pendingEvent46=false;interactionNode46=nil;effects[9970001]=nil;effects[9970002]=nil;Update()
 end
 return n
end
