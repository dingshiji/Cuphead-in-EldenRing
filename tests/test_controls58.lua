local riding53=false
local rideMovement55=0
local mountedGroundEvents56=0
local oldNode56=IsNodeActive
function IsNodeActive(...)
 for _,name in ipairs({...}) do if name=='RideMagicLoop' or name=='Gesture_093_Loop' or name=='Gesture_093_Loop00' then return FALSE end end
 return oldNode56(...)
end
local oldHalf56=ExecEventHalfBlendNoReset
function ExecEventHalfBlendNoReset(e,layer)
 if riding53 and (e==Event_GestureStart or e==Event_GestureLoopStart) then mountedGroundEvents56=mountedGroundEvents56+1 end
 return oldHalf56(e,layer)
end
function RideMagicLoop_onUpdate() return FALSE end
function RideCommonFunction() return FALSE end
function RideRequestFunction(kind,turn,lower) rideMovement55=rideMovement55+1;if lower==FALSE then ExecEventNoReset('RideIdle') end;return FALSE end
local envBefore53=env
function env(command,arg)
 if command==IsOnMount then return riding53 and TRUE or FALSE end
 return envBefore53(command,arg)
end
function ExecRideAttack() return 'native ride attack' end
local guardCount53=0
local actBefore53=act
function act(command,...)
 local a={...}
 if command==AddSpEffect and a[1]==9900530 then guardCount53=guardCount53+1 end
 if command==AddSpEffect and a[1] then
  local source=CupheadVariantSources[a[1]] or a[1]
  if source>=9900600 and source<9900700 then fired[#fired+1]=source end
 end
 return actBefore53(command,...)
end
local allowMountedMarker58=true
local nativeUpdate58=Update
function Update()
 nativeUpdate58()
 effects[9900214]=allowMountedMarker58 and riding53 and lastEvent=='W_RideMagicLoop' and animationTime>=.08 or nil
end
function TestControls58()
 local checks=0
 local function check(v,m) assert(v,m);checks=checks+1 end
 for _,fps in ipairs({30,60,120}) do
  frameDt=1/fps;pressed={};riding53=false;interactionNode46=nil;pendingEvent46=false;falling=false;damaged=false;hp=100
  variables.MoveAngle=0;variables.MoveSpeedLevel=0;variables.IsLockon=false
  effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
  local function frames(seconds,plane)
   for i=1,math.ceil(seconds*fps) do if plane then effects[9900510]=true end;Update() end
  end
  -- Credits come through the same native HP receipts as ground attacks.
  local total=0
  io={open=function(path)
   if not string.find(path,'hit%-energy38') then return nil end
   return {read=function() return 'EN38 0000000000000053 0000000000000053 '..total..'\n' end,close=function() end}
  end}
  frames(.2);total=8000;frames(.2);check(cardcount()==5,'five cards prepared')
  effects[49501]=true;pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={};frames(.7,true)
  local before=#fired;pressed={[ACTION_ARM_L1]=true};frames(.3,true)
  check(not effects[9900200] and cardcount()==5,'LB changes weapon with no parry/no spending')
  pressed={[ACTION_ARM_R1]=true};frames(.8,true)
  check(#fired>before and fired[#fired]==9900610,'LB selects bombs for RB '..tostring(#fired)..'/'..before..' last='..tostring(fired[#fired]))
  pressed={};frames(.2,true);before=#fired
  pressed={[ACTION_ARM_R2]=true};frames(.3,true);pressed={};frames(.4,true)
  check(cardcount()==4,'RT consumes one card, not five')
  check(fired[#fired-1]==9900611 and fired[#fired]==9900612,'RT launches small-bomb waves')
  total=total+1600;frames(.3,true);check(cardcount()==5,'one card regained')
  pressed={[ACTION_ARM_L2]=true};Update();pressed={};frames(.2,true)
  check(cardcount()==0 and effects[9900503],'LT starts five-card bomb super')
  frames(4.5,true)
  pressed={[ACTION_ARM_SP_MOVE]=true};frames(.1,true)
  check(effects[9900502] and effects[9900506] and effects[9900530],'B shows miniature and entry guard')
  local guards=guardCount53;frames(.5,true);check(not effects[9900530] and guardCount53==guards,'holding B cannot extend protection')
  pressed={};frames(.2,true);check(effects[9900501] and effects[9900505] and not effects[9900502] and not effects[9900506],'release B restores regular aircraft')
  pressed={[ACTION_ARM_L1]=true};Update();pressed={};frames(.1,true)
  pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={};frames(.3)
  check(not effects[9900501] and not effects[9900502] and not effects[9900505] and not effects[9900506] and not effects[9900530],'X exits and removes shrink protection')
  -- Mounted fire must preserve the ride state and continue horse movement.
  riding53=true;weaponCategory=9900;lastEvent='RideIdle';frames(.5)
  total=total+8000;frames(.2);check(cardcount()==5,'mounted hit credits retained')
  before=#fired;pressed={[ACTION_ARM_R1]=true,[ACTION_ARM_R2]=true,[ACTION_ARM_L2]=true};frames(1)
  check(#fired>before and fired[#fired]==9901000,'mounted RB ordinary Peashooter')
  check(cardcount()==5 and not effects[9900211],'mounted EX/super do not consume cards or guard')
  check(lastEvent=='W_RideMagicLoop','mounted firing stays in the native mounted state')
   check(mountedGroundEvents56==0,'riding attack never enters an on-foot gesture')
   local rides=rideMovement55;RideMagicLoop_onUpdate();check(rideMovement55>rides,'riding locomotion still serviced while aiming')
  check(ExecRideAttack()==FALSE,'native horse melee blocked while Cuphead shooting')
  pressed={};frames(.3);riding53=false;frames(.3)
  check(ExecRideAttack()=='native ride attack','native fallback outside mounted form')
 end
 return checks
end

function TestMountedMarker58()
 local checks=0
 local function check(v,m) assert(v,m);checks=checks+1 end
 for _,fps in ipairs({30,60,120}) do
  frameDt=1/fps
  local function frames(t) for i=1,math.ceil(t*fps) do Update() end end
  for cat=9900,9905 do
   riding53=false;pressed={};effects[9900000]=nil;Update()
   effects[9900000]=true;hp=100;damaged=false;falling=false
   interactionNode46=nil;pendingEvent46=false;lastEvent='W_Idle';Update();Update()
   riding53=true;weaponCategory=cat;lastEvent='RideIdle';frames(.4)
   local before=#fired;allowMountedMarker58=false;pressed={[ACTION_ARM_R1]=true};frames(.6)
   check(#fired==before,'no shot until actual animation marker: '..cat)
   check(lastEvent=='W_RideMagicLoop','native riding pose selected: '..cat)
   allowMountedMarker58=true;frames(1.4)
   if cat==9903 then pressed={};frames(.4) end
   check(#fired>before,'mounted weapon fires after marker: '..cat)
   check(mountedGroundEvents56==0,'no ground gesture / forced dismount: '..cat)
   pressed={};frames(.5)
   check(not effects[9900214],'release removes marker: '..cat)
  end
  weaponCategory=9900;pressed={[ACTION_ARM_R1]=true};frames(.5)
  local before=#fired;allowMountedMarker58=false;frames(.5)
  check(#fired==before,'losing readiness stops firing')
  allowMountedMarker58=true;frames(.5);check(#fired>before,'readiness recovery resumes fire')
  interactionNode46='TalkLoop';lastEvent='native:talk';before=#fired;frames(.5)
  check(#fired==before and not effects[9900214],'interaction interrupts mounted fire and clears marker')
  interactionNode46=nil;lastEvent='RideIdle';frames(.4)
  check(#fired==before,'held fire is not replayed after interaction')
  pressed={};frames(.2);pressed={[ACTION_ARM_R1]=true};frames(.4)
  check(#fired>before,'fresh press after interaction resumes fire')
  pressed={};frames(.4);riding53=false;lastEvent='W_Idle';frames(.4)
  check(not effects[9900214],'dismount clears mounted readiness')
 end
 return checks
end
