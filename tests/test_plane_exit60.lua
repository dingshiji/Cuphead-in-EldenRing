local nativeAllBody60=ExecEventAllBody
local falls60=0
local prematureFall60=0
function ExecEventAllBody(e)
 if e=='W_FallStart' then
  falls60=falls60+1
  local _,_,active=TestCardState59()
  if active then prematureFall60=prematureFall60+1 end
 end
 return nativeAllBody60(e)
end
local nativeTurn60=act
local turnStopped60=false
local competingTurns60=0
function act(c,...)
 local a={...}
 if c==SetTurnSpeed then turnStopped60=a[1]==0 end
 if c==TurnToLockonTargetImmediately and not turnStopped60 then competingTurns60=competingTurns60+1 end
 return nativeTurn60(c,...)
end
function TestPlaneExit60()
 local n=0
 local function check(v,m) assert(v,m);n=n+1 end
 for _,fps in ipairs({30,60,120}) do
  frameDt=1/fps;interactionNode46=nil;pendingEvent46=false;pressed={};falling=false
  variables.MoveAngle=0;variables.MoveSpeedLevel=0;variables.IsLockon=false
  effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
  effects[49501]=true;Update()
  for k=1,fps do effects[9900510]=true;Update() end
  check(effects[9900501],'test entered full-size plane')
  variables.IsLockon=true;variables.MoveAngle=90;variables.MoveSpeedLevel=1
  local bad=competingTurns60
  for k=1,fps do turnStopped60=false;effects[9900510]=true;Update() end
  check(competingTurns60==bad,'each target-facing turn suppresses the competing gesture yaw first')
  variables.MoveSpeedLevel=0
  local count=falls60
  -- Stale TRUE grounded flag used to select W_Idle and leave gravity disabled.
  falling=false;pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={}
  check(falls60==count+1,'X release enters fall even with stale grounded flag')
  check(prematureFall60==0,'native fall transition sees flight ownership released')
  check(not effects[9900501] and not effects[9900510],'flight model and animation marker removed')
  -- The native item action can overwrite that event. Re-enter falling on commit.
  lastEvent='W_ItemDrinkStart_Upper';effects[49501]=true;Update()
  check(falls60==count+2 and lastEvent=='W_FallStart','toggle-item commit restores fall after item animation')
  for k=1,fps do Update() end
  check(falls60==count+2,'fall is not restarted each frame')
 end
 return n
end
