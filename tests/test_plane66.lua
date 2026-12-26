function TestPlaneExit66()
 local n=0
 local function check(v,m) assert(v,m);n=n+1 end
 for _,fps in ipairs({30,60,120}) do
  for _,move in ipairs({0,1}) do
   frameDt=1/fps;pressed={};riding53=false;interactionNode46=nil;pendingEvent46=false;falling=false;damaged=false;hp=100
   variables.MoveAngle=0;variables.MoveSpeedLevel=move;variables.IsLockon=false
   effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
   -- The native item may succeed on entry; it CANNOT succeed while hovering.
   effects[49501]=true;pressed={[ACTION_ARM_USE_ITEM]=true};Update()
   for k=1,fps do effects[9900510]=true;Update() end
   check(TestCardState59()==0,'entry preserves empty cards')
   local _,_,active=TestCardState59();check(active,'holding entry X never toggles back')
   pressed={};Update();falling=false -- stale grounded flag is the reported case
   local before=nativeJumps
   pressed={[ACTION_ARM_USE_ITEM]=true};Update()
   _,_,active=TestCardState59();check(not active,'X releases controller without native item receipt')
   check(not effects[9900501] and not effects[9900510],'plane/model markers cleared')
   for k=1,math.ceil(.8*fps) do Update() end
   check(nativeJumps==before+1,'one native hop without any successful item commit')
   check(lastEvent~='W_ItemDrinkStart_Upper','held exit X cannot replace hop with item')
   pressed={};Update();effects[49501]=true;Update()
   for k=1,math.ceil(.3*fps) do effects[9900510]=true;Update() end
   _,_,active=TestCardState59();check(active,'next grounded use enters plane, never consumes stale exit')
   check(nativeJumps==before+1,'fresh plane entry does not jump')
   pressed={};Update();pressed={[ACTION_ARM_USE_ITEM]=true};Update();pressed={}
   interactionNode46='Event';lastEvent='native:fog';before=nativeJumps
   for k=1,fps do Update() end
   check(nativeJumps==before and lastEvent=='native:fog','native interaction cancels pending exit hop')
   interactionNode46=nil
  end
 end
 return n
end
