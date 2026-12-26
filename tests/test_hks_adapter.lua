-- Native env/act boundary mock; tests HUD/effect wiring, not Havok/renderer behavior.
TRUE=1;FALSE=0
UPPER=1;ALLBODY=0;LOWER=2;Event_GestureStart={'W_GestureStart'};Event_Move={'W_Move'}
PLAYER_STATE_MOVE=1;LOWER_MOVE=1;LOWER_IDLE=0;LOWER_END_TURN=3
QUICKTYPE_NORMAL=0;HAND_RIGHT=0;ESTEP_NONE=0;TURN_TYPE_DEFAULT=0
c_Style=HAND_RIGHT;EVASION_WEIGHT_INDEX_OVERWEIGHT=3;STAMINA_REDUCE_JUMP=10
ACTION_ARM_USE_ITEM='ACTION_ARM_USE_ITEM'
io=function() end -- native HKS maps missing globals to a dummy function
local hudOrder={}
local effects={ [9900000]=true };local pressed={};local hp=100;local fired={}
local variables={MoveAngle=0,MoveSpeedLevel=0,IsLockon=false}
local lastEvent=nil;local movement=1;local nativeRolling=0;local falling=false;local damaged=false
local nativeJumps=0;local fp=80;local weaponCategory=9900
local inputResets=0
local locomotion=0;local turnAngle=nil;local itemUses=0
local suppressJumpRequest=false;local stamina=100
local cachedGesture=nil
local frameDt=.016
local cardcount
function SetVariable(k,v) variables[k]=v end
function GetVariable(k) if variables[k]~=nil then return variables[k] end;return 0 end
function ExecEventAllBody(e) cachedGesture=nil;lastEvent=e end
function ExecEvent(e)
    lastEvent=e
    cachedGesture=nil
    if e=='W_Jump_F' or e=='W_Jump_N' or e=='W_Jump_D' then nativeJumps=nativeJumps+1 end
end
function AddStamina() end
function SetWeightIndex() variables.EvasionWeightIndex=0 end
function SetAIActionState() end
function ResetRequest() inputResets=inputResets+1 end
function ExecEventNoReset(e) cachedGesture=nil;lastEvent=e;if e=='W_Idle' then locomotion=0 end end
function ExecEventHalfBlendNoReset(e,layer)
    assert(e)
    if e==Event_Move then cachedGesture=nil;lastEvent=layer==UPPER and 'W_Move_Upper' or 'W_Move';locomotion=1
    else
        if not lastEvent or not string.find(lastEvent,'^gesture:') then cachedGesture=nil end
        cachedGesture=cachedGesture or variables.GestureID
        lastEvent='gesture:'..cachedGesture..':'..layer
    end
end
function ExecEventHalfBlend(e,layer) inputResets=inputResets+1;ExecEventHalfBlendNoReset(e,layer) end
function IsNodeActive(...)
    local current=lastEvent and tonumber(string.match(lastEvent,'^gesture:(%d+):'))
    for _,name in ipairs({...}) do
        local id=tonumber(string.match(name,'^Gesture_(%d+)_'))
        if current~=nil and id==current then return TRUE end
    end
    return FALSE
end
function GestureStart_Upper_onUpdate() nativeRolling=nativeRolling+1 end
function GetLocomotionState() return locomotion end
function GetHalfBlendInfo() return locomotion==1 and UPPER or ALLBODY,locomotion==1 and LOWER_MOVE or LOWER_IDLE end
function HalfBlendUpperCommonFunction() return FALSE end
function MoveStart(layer,event)
    if variables.MoveSpeedLevel<=0 then return FALSE end
    ExecEventHalfBlendNoReset(event,layer);return TRUE
end
function ExecQuickTurn() return FALSE end
function ExecHandChange() return FALSE end
function ExecArtsStanceOnCancelTiming() return FALSE end
function ExecItem()
    if not pressed[ACTION_ARM_USE_ITEM] then return FALSE end
    itemUses=itemUses+1;lastEvent='W_ItemDrinkStart_Upper';return TRUE
end
function ItemCommonFunction() return FALSE end
function StealthItemCommonFunction() return FALSE end
function QuickItemCommonFunction() return FALSE end
function WeaponChangeCommonFunction() return FALSE end
function ExecFallStart() return falling and TRUE or FALSE end
FALL_TYPE_DEFAULT=0
function ExecPassiveAction()
    if damaged then return TRUE end
    return ExecFallStart(FALL_TYPE_DEFAULT)
end
local animationTime=0;local animationEvent=nil;local allowMarkers=true
function Update()
    if lastEvent~=animationEvent then animationEvent=lastEvent;animationTime=0 end
    animationTime=animationTime+frameDt
    effects[9900212]=allowMarkers and lastEvent=='gesture:2:0' and animationTime>=.4 and animationTime<7.8 or nil
    effects[9900213]=allowMarkers and lastEvent=='gesture:8:0' and animationTime>=.24 and animationTime<.6 or nil
end
function ExecAttack() return 'vanilla' end
function ExecMagic() return 'vanilla' end
function ExecJumpMagic() return 'vanilla' end
function ExecEvasion() return 'vanilla' end
function ExecWeaponChange()
    if pressed[ACTION_ARM_CHANGE_WEAPON_R] then
        weaponCategory=(weaponCategory-9899)%3+9900
        lastEvent='W_WeaponChange';return TRUE
    end
    return 'vanilla'
end
function ExecGuard() return 'vanilla' end
function ExecArtsStance() return 'vanilla' end
function ExecGesture() return 'vanilla' end
function ExecJump()
    if not pressed[ACTION_ARM_CHANGE_STYLE] or falling then return FALSE end
    nativeJumps=nativeJumps+1
    lastEvent=variables.MoveSpeedLevel>.6 and 'W_Jump_F' or 'W_Jump_N'
    return TRUE
end
function env(command,arg)
    assert(command~=nil,'env called with missing constant')
    if command==GetSpEffectID then return effects[arg] and TRUE or FALSE end
    if command==ObtainedDT then return frameDt*1000 end
    if command==GetHP then return hp end
    if command==HasReceivedAnyDamage then return damaged and TRUE or FALSE end
    if command==GetFP then return fp end
    if command==GetEquipWeaponSpecialCategoryNumber then return weaponCategory end
    if command==GetStamina then return stamina end
    if command==GetJumpAngle then return variables.MoveAngle*100 end
    if command==IsFalling then return falling and TRUE or FALSE end
    if command==IsTruelyLanding then return falling and FALSE or TRUE end
    if command==ActionDuration then return pressed[arg] and 16 or 0 end
    if command==ActionRequest then
        if arg==ACTION_ARM_CHANGE_STYLE and suppressJumpRequest then return FALSE end
        return pressed[arg] and TRUE or FALSE
    end
    return FALSE
end

function TestEnergyIntegration38()
    local tests=0
    local total=0;local readable=true;local owner='0000000000000000'
    io={open=function(path)
        if not readable or not string.find(path,'hit%-energy38') then return nil end
        return {read=function() return 'EN38 0000000000000038 '..owner..' '..total..'\n' end,close=function() end}
    end}
    effects[9900000]=nil;pressed={};hp=100;falling=false;damaged=false
    for i=1,10 do Update() end
    effects[9900000]=true;for i=1,10 do Update() end
    assert(cardcount()==0,'new native counter does not grant old energy');tests=tests+1
    owner='00000000000001bc'
    for i=1,40 do total=total+40;fp=40;Update() end
    for i=1,10 do fp=1600;Update() end
    assert(cardcount()==1,'native forty Peashooter hits give one card without FP double counting');tests=tests+1
    readable=false
    for i=1,40 do total=total+40;fp=1600;Update() end
    assert(cardcount()==1,'unreadable native counter cannot fall back and duplicate FP energy');tests=tests+1
    readable=true;for i=1,10 do Update() end
    assert(cardcount()==2,'native counter catches up after unreadable snapshots');tests=tests+1
    for i=1,30 do Update() end
    assert(cardcount()==2,'repeated counter reads grant nothing');tests=tests+1
    hp=0;total=total+1600;for i=1,10 do Update() end
    hp=100;for i=1,10 do Update() end
    assert(cardcount()==0,'death and respawn clear cards without replaying prior damage');tests=tests+1
    total=total+1600;for i=1,10 do Update() end
    assert(cardcount()==1,'new live hits grant energy after respawn');tests=tests+1
    total=total+16000;for i=1,10 do Update() end
    assert(cardcount()==5,'native damage source still respects five-card cap');tests=tests+1
    print('ENERGY_ADAPTER38_OK '..tests)
    return tests
end

-- A native zero-damage sensor can refresh the pink effect continuously while
-- its visible parent passes the player. The press must discard the OLD effect,
-- but the next sensor contact in the new window must still be accepted.
function TestParryRearm39(mode)
    local tests=0;local traces={}
    local function check(v,label) assert(v,label);tests=tests+1 end
    io={open=function(path,access)
        if access=='a' and string.find(path,'runtime%-v3') then
            return {write=function(_,line) traces[#traces+1]=line end,close=function() end}
        end
        return nil
    end}
    local function successCount()
        local n=0;for _,line in ipairs(traces) do if line=='pink parry +15\n' then n=n+1 end end
        return n
    end
    local function tick(n)
        for i=1,n or 1 do
            if mode=='plane' then effects[9900510]=true end
            Update()
        end
    end
    local function reset(fps,air)
        frameDt=1/fps;pressed={};hp=100;damaged=false;fp=0
        effects[9900000]=nil;tick(1)
        effects[9900910]=nil;effects[9900920]=nil;effects[9900201]=nil
        effects[9900000]=true;falling=air;variables.IsLockon=true
        variables.MoveSpeedLevel=0;lastEvent='W_Idle';cachedGesture=nil;tick(2)
        if mode=='plane' then TestFlightToggle39();tick(math.ceil(.5*fps)) end
        traces={}
    end
    for _,fps in ipairs({30,60,120}) do
        for _,air in ipairs({false,true}) do
            reset(fps,air)
            effects[9900910]=true;tick(2) -- Pre-press contact stays present.
            pressed[ACTION_ARM_L1]=true;tick(1)
            check(cardcount()==0 and successCount()==0,'press cannot reward an old contact')
            local discarded=not effects[9900910]
            effects[9900910]=true;tick(1) -- A new child-sensor collision after the press.
            check(cardcount()==1 and successCount()==1,'new contact after press must parry despite pre-contact')
            check(discarded,'new attempt clears the old native pink effect')
            check(effects[9900920] and effects[9900201],'success requests absorption and brief recovery')
            check(not effects[9900910] and not effects[9900200],'success clears contact and parry window')
            effects[9900910]=true;tick(math.ceil(1.1*fps))
            check(cardcount()==1 and successCount()==1,'held button and repeated sensors cannot give extra cards')

            -- The object has already left: no new sensor is emitted after press.
            pressed={};tick(1);pressed[ACTION_ARM_L1]=true;tick(1)
            tick(math.ceil(1.1*fps))
            check(cardcount()==1 and successCount()==1,'stale effect without new collision cannot be harvested')
            check(not effects[9900200],'expired attempt removes its pink window')

            pressed={};tick(1);pressed[ACTION_ARM_L1]=true;tick(1)
            tick(math.ceil(.18*fps));effects[9900910]=true;tick(1)
            check(cardcount()==2 and successCount()==2,'later independent contact can grant the next card')
            tick(math.ceil(1.1*fps));pressed={};tick(1)
            pressed[ACTION_ARM_L1]=true;tick(1);hp=0;effects[9900910]=true;tick(1)
            check(successCount()==2,'death cannot confirm a parry')
        end
    end
    frameDt=.016
    print('PARRY_REARM39_'..mode..'_OK '..tests)
    return tests
end

function TestDashReentry37()
    local tests=0
    local function check(v,label) assert(v,label);tests=tests+1 end
    local function reset(air,angle,fps)
        frameDt=1/fps;pressed={};damaged=false;hp=100;weaponCategory=9900
        effects[9900000]=nil;Update();effects[9900000]=true
        falling=air;variables.MoveSpeedLevel=1;variables.MoveAngle=angle
        variables.IsLockon=true;lastEvent='W_Idle';cachedGesture=nil;Update()
    end
    -- Regression: a pending parry must not rewrite GestureID after dash wins.
    for _,fps in ipairs({30,60,120}) do
        for _,air in ipairs({false,true}) do
            for _,case in ipairs({{0,3},{90,7},{180,4},{-90,6}}) do
                reset(air,case[1],fps)
                pressed[ACTION_ARM_L1]=true;Update()
                pressed={[ACTION_ARM_SP_MOVE]=true};Update()
                for i=1,math.ceil(.11*fps) do Update() end
                check(variables.GestureID==case[2],'queued parry must not replace dash selection')
                check(lastEvent=='gesture:'..case[2]..':0','correct dash clip after parry')
                check(not effects[9900200],'cancelled parry window is removed')
                pressed={};for i=1,math.ceil(.65*fps) do Update() end
                check(not effects[9900210] and movement==1,'dash completion restores controls')
                -- The selector-cache model now leaves the finger clip selected
                -- unless BOTH layers exit before the next gesture request.
                reset(air,case[1],fps)
                pressed[ACTION_ARM_R1]=true;for i=1,math.ceil(.4*fps) do Update() end
                check(lastEvent=='gesture:0:1','test begins in cached finger pose')
                local before=#fired
                pressed[ACTION_ARM_SP_MOVE]=true;Update()
                check(lastEvent=='W_Idle' or lastEvent=='W_Jump_Loop','dash exits previous pose')
                for i=1,math.ceil(.10*fps) do Update() end
                check(lastEvent=='gesture:'..case[2]..':0','dash replaces cached finger clip')
                check(#fired==before,'no ordinary shots during dash transition')
                check(effects[9900210],'dash remains active after entry')
                damaged=true;GestureStart_Upper_onUpdate();Update()
                check(not effects[9900210] and movement==1,'damage clears active dash')
                damaged=false;pressed={};for i=1,math.ceil(.20*fps) do Update() end
                check(not effects[9900210],'cancelled dash cannot reappear from pending pose')
            end
        end
    end
    frameDt=.016
    print('DASH_REENTRY37_OK '..tests)
    return tests
end
function act(command,arg)
    assert(command~=nil,'act called with missing constant')
    if command==AddSpEffect then
        if arg>=9902000 and arg<=9902009 and not effects[arg] then hudOrder[#hudOrder+1]=arg end
        effects[arg]=true
        if arg==9900902 then fp=0 end
        local source=type(CupheadVariantSources)=='table' and CupheadVariantSources[arg] or arg
        if source>=9901000 and source<=9901301 then fired[#fired+1]=source end
    elseif command==ClearSpEffect then effects[arg]=nil
        for i=#hudOrder,1,-1 do if hudOrder[i]==arg then table.remove(hudOrder,i) end end
    elseif command==SetMovementScaleMult then movement=arg end
    if command==TurnToLockonTargetImmediately then turnAngle=arg end
end
cardcount=function()
    local full=0
    assert(#hudOrder==5,'exactly five ordered HUD slots')
    for i,id in ipairs(hudOrder) do assert(math.floor((id-9902000)/2)==i-1,'fixed left-to-right card order') end
    for slot=0,4 do
        local empty=9902000+slot*2
        assert((effects[empty] and not effects[empty+1]) or (effects[empty+1] and not effects[empty]),'exactly one icon per slot')
        if effects[empty+1] then full=full+1 end
    end
    return full
end
function TestCupheadAdapter()
    local tests=0
    Update();Update();assert(cardcount()==0);tests=tests+1
    assert(not effects[9900001],'fresh character is vulnerable without debug helper');tests=tests+1
    effects[9900001]=true;for i=1,5 do Update() end
    assert(not effects[9900001],'old saved god effect is removed while default is off');tests=tests+1
    for card=1,5 do
        for hit=1,15 do fp=107;Update();assert(fp==0,'receipt acknowledged');Update() end
        assert(cardcount()==card,'HUD must match full card count');tests=tests+1
    end
    pressed[ACTION_ARM_R2]=true;Update();assert(cardcount()==5 and lastEvent=='W_Idle');tests=tests+1
    for i=1,8 do Update() end;assert(lastEvent=='gesture:8:0');tests=tests+1
    for i=1,20 do Update() end;assert(fired[#fired]==9901100);tests=tests+1
    for i=1,60 do Update() end;assert(cardcount()==4);tests=tests+1
    pressed={};Update()
    for i=1,15 do Update();fp=107;Update();Update() end
    pressed[ACTION_ARM_L2]=true;Update();Update();assert(cardcount()==0);tests=tests+1
    hp=0;Update()
    for i=9902000,9902009 do assert(not effects[i],'dead player cards cleared') end;tests=tests+1
    hp=100;pressed={};Update();Update();assert(cardcount()==0);tests=tests+1
    -- An air dash must survive the stock fall transition and stay mobile beyond
    -- the old 0.22 s cutoff, then restore movement/gravity and its fall callback.
    falling=true;variables.MoveAngle=90;variables.MoveSpeedLevel=1
    variables.IsLockon=true;pressed[ACTION_ARM_SP_MOVE]=true;Update()
    assert(lastEvent=='W_Jump_Loop','dash leaves both gesture layers first');tests=tests+1
    for i=1,4 do Update() end
    assert(lastEvent=='gesture:7:0' and movement==1 and turnAngle==0);tests=tests+1
    pressed={}
    for i=1,16 do GestureStart_Upper_onUpdate();Update() end
    assert(effects[9900210] and movement==1 and nativeRolling==0,'dash must not be truncated by fall');tests=tests+1
    for i=1,20 do if effects[9900210] then GestureStart_Upper_onUpdate() end;Update() end
    assert(not effects[9900210] and movement==1 and lastEvent=='W_Jump_Loop','idle lock-on must not re-enter aim after dash');tests=tests+1
    assert(ExecFallStart()==TRUE,'fall restored after dash');tests=tests+1
    falling=false;for i=1,40 do Update() end
    pressed[ACTION_ARM_SP_MOVE]=true;Update();damaged=true;GestureStart_Upper_onUpdate()
    assert(not effects[9900210] and movement==1,'damage must interrupt dash');tests=tests+1
    damaged=false;pressed={};falling=true
    Update();pressed[ACTION_ARM_L1]=true;Update()
    for i=1,8 do Update() end
    assert(effects[9900200] and lastEvent=='gesture:1:0' and ExecGuard()==FALSE,'LB enters fresh authored parry and suppresses native guard');tests=tests+1
    assert(not effects[9900920],'pressing parry without contact must not trigger a success burst');tests=tests+1
    falling=false -- Gravity-disabled airborne animation may no longer report IsFalling.
    effects[9900910]=true;damaged=true;GestureStart_Upper_onUpdate()
    assert(effects[9900200],'pink contact must reach controller before passive damage cancellation');tests=tests+1
    Update();damaged=false;assert(cardcount()==1 and lastEvent=='W_Jump_N','airborne parry grants card even when engine reports zero-HP hit');tests=tests+1
    assert(effects[9900920],'confirmed pink contact emits native absorber at the contact window');tests=tests+1
    effects[9900910]=nil;pressed={};Update()
    pressed[ACTION_ARM_L2]=true;Update();assert(cardcount()==1 and effects[9900221],'insufficient super preserves energy and shows hint');tests=tests+1
    effects[9900000]=nil;Update();assert(ExecAttack()=='vanilla');tests=tests+1
    -- Lock-on only turns the player. Fire creates a gesture which retains native controls.
    effects[9900000]=true;variables.IsLockon=true;variables.MoveSpeedLevel=0
    falling=false;pressed={};lastEvent='W_Idle';local resets=inputResets;Update()
    assert(lastEvent=='W_Idle' and turnAngle==0,'lock-on must not raise the hand');tests=tests+1
    pressed[ACTION_ARM_R1]=true;Update();assert(lastEvent=='gesture:0:1')
    assert(inputResets==resets,'aim-only refresh preserves pending native inputs');tests=tests+1
    pressed[ACTION_ARM_CHANGE_STYLE]=true;GestureStart_Upper_onUpdate()
    assert(nativeJumps==1 and lastEvent=='W_Jump_N','locked finger aim must allow native jump');tests=tests+1
    pressed[ACTION_ARM_R1]=true
    local before=#fired
    for i=1,10 do Update() end
    assert(lastEvent=='W_Jump_N' and #fired==before,'takeoff must not be overwritten by held aim/fire');tests=tests+1
    falling=true
    for i=1,30 do Update() end
    assert(lastEvent=='gesture:0:1' and #fired>before,'airborne finger shooting resumes after takeoff');tests=tests+1
    GestureStart_Upper_onUpdate()
    assert(nativeJumps==1,'holding jump in midair must not create another jump');tests=tests+1
    -- Preserve native directional jump selection for a moving locked character.
    falling=false;variables.MoveSpeedLevel=1;pressed={[ACTION_ARM_R1]=true};for i=1,12 do Update() end
    pressed[ACTION_ARM_CHANGE_STYLE]=true;GestureStart_Upper_onUpdate()
    assert(nativeJumps==2 and lastEvent=='W_Jump_F','moving lock-on uses native directional jump');tests=tests+1
    -- Jump+lock acquired in one frame can originate from a native movement callback.
    effects[9900000]=nil;pressed={};Update()
    effects[9900000]=true;variables.MoveSpeedLevel=0;variables.IsLockon=false;Update()
    pressed[ACTION_ARM_CHANGE_STYLE]=true;assert(ExecJump()==TRUE)
    variables.IsLockon=true;Update()
    assert(lastEvent=='W_Jump_N','new lock-on must not replace a jump started by native locomotion');tests=tests+1
    -- Test a grounded, firing character starting to move and then releasing fire.
    effects[9900000]=nil;pressed={};Update();effects[9900000]=true;falling=false
    variables.IsLockon=false;variables.MoveSpeedLevel=0;locomotion=0;Update()
    pressed[ACTION_ARM_R1]=true;local shots=#fired;Update()
    assert(lastEvent=='gesture:0:1' and #fired==shots,'unlocked fire first raises the finger gun');tests=tests+1
    for i=1,8 do Update() end
    assert(#fired>shots,'unlocked fire shoots after raising the hand');tests=tests+1
    variables.MoveSpeedLevel=1;GestureStart_Upper_onUpdate()
    assert(locomotion==1,'native lower-body movement starts while aiming');tests=tests+1
    pressed={};Update()
    assert(lastEvent=='W_Move_Upper' and locomotion==1,'releasing fire preserves ongoing movement');tests=tests+1
    -- All four locked directions keep yaw pointed at the target.
    variables.IsLockon=true
    for _,case in ipairs({{0,3},{90,7},{180,4},{-90,6}}) do
        pressed={};for i=1,35 do Update() end
        variables.MoveAngle=case[1];pressed[ACTION_ARM_R1]=true;Update()
        pressed[ACTION_ARM_SP_MOVE]=true;Update()
        assert(lastEvent=='W_Idle','locked dash exits cached aiming gesture');tests=tests+1
        for i=1,4 do Update() end
        assert(lastEvent=='gesture:'..case[2]..':0' and turnAngle==0,'four-way dash interrupts shooting without turning away');tests=tests+1
    end
    pressed={};for i=1,35 do Update() end
    pressed[ACTION_ARM_R1]=true;Update();pressed[ACTION_ARM_USE_ITEM]=true
    GestureStart_Upper_onUpdate()
    assert(itemUses==1 and lastEvent=='W_ItemDrinkStart_Upper','drink from finger aim');tests=tests+1
    pressed[ACTION_ARM_USE_ITEM]=nil;shots=#fired
    for i=1,30 do ItemCommonFunction();Update() end
    assert(lastEvent=='W_ItemDrinkStart_Upper' and #fired==shots,'held fire cannot replace drinking');tests=tests+1
    for i=1,25 do Update() end
    assert(lastEvent=='gesture:0:1' and #fired>shots,'shooting resumes when drinking finishes');tests=tests+1
    for id=9902100,9902108 do assert(not effects[id],'no ammo letter tiles') end;tests=tests+1
    -- The real native jump receives our captured button press after the game
    -- clears ActionRequest. Repeat complete land/jump cycles while holding fire.
    for cycle=1,5 do
        falling=false;effects[140]=true;effects[145]=true
        pressed={[ACTION_ARM_R1]=true};for i=1,25 do Update() end
        local jumps=nativeJumps;suppressJumpRequest=true
        pressed[ACTION_ARM_CHANGE_STYLE]=true;Update()
        assert(nativeJumps==jumps+1,'captured jump survives cleared request and stale grounded animation flags');tests=tests+1
        pressed[ACTION_ARM_CHANGE_STYLE]=nil;falling=true
        for i=1,40 do Update();GestureStart_Upper_onUpdate() end
        assert(nativeJumps==jumps+1,'airborne aim cannot trigger another jump');tests=tests+1
        falling=false
        pressed[ACTION_ARM_CHANGE_STYLE]=true;Update()
        assert(lastEvent=='W_Jump_Land_N','landing briefly owns the pose');tests=tests+1
        for i=1,9 do Update() end
        assert(nativeJumps==jumps+2,'press on landing buffers into the next native jump');tests=tests+1
        falling=true;pressed[ACTION_ARM_CHANGE_STYLE]=nil
        for i=1,45 do Update() end
    end
    falling=false;pressed={};effects[140]=nil;effects[145]=nil
    for i=1,25 do Update() end
    local jumps=nativeJumps;stamina=0;pressed[ACTION_ARM_CHANGE_STYLE]=true;Update()
    assert(nativeJumps==jumps,'buffer does not bypass native stamina check');tests=tests+1
    stamina=100;suppressJumpRequest=false
    -- Actual right-hand equipment selects matching ordinary and EX emitters.
    effects[9900000]=nil;pressed={};Update();effects[9900000]=true;Update();Update()
    assert(ExecWeaponChange()=='vanilla','native weapon cycling remains enabled');tests=tests+1
    for _,case in ipairs({{9900,9901000,9901100,1},{9901,9901005,9901105,1},{9902,9901148,9901133,14}}) do
        weaponCategory=case[1];pressed={};for i=1,35 do Update() end
        local volleyStart=#fired
        pressed[ACTION_ARM_R1]=true
        for i=1,20 do Update() end
        assert(fired[#fired]==case[2],'shot follows actual right-hand weapon');tests=tests+1
        if case[1]==9902 then
            assert((#fired-volleyStart)%9==0,'ordinary spread always emits nine pellets')
            for i=1,9 do assert(fired[#fired-9+i]==9901139+i,'nine distinct cone directions') end
            tests=tests+1
        end
        pressed={};for i=1,30 do Update() end
        for i=1,15 do fp=107;Update();Update() end
        local beforeCards=cardcount();local old=#fired
        pressed[ACTION_ARM_R2]=true;for i=1,60 do Update() end
        assert(fired[#fired]==case[3] and #fired-old==case[4],'equipped EX fires one complete volley');tests=tests+1
        if case[1]==9902 then
            for i=1,14 do assert(fired[old+i]==9901119+i,'14 distinct EX directions') end
            tests=tests+1
        end
        assert(cardcount()==beforeCards-1,'EX consumes exactly one card');tests=tests+1
    end
    pressed={};for i=1,30 do Update() end
    local beforeCards=cardcount();fp=1600;Update();Update()
    assert(cardcount()==beforeCards+1,'simultaneous generic hit receipts accumulate');tests=tests+1
    pressed={[ACTION_ARM_R1]=true};for i=1,20 do Update() end
    pressed[ACTION_ARM_CHANGE_WEAPON_R]=true
    assert(ExecWeaponChange()==TRUE,'switch accepted during shooting');tests=tests+1
    pressed[ACTION_ARM_CHANGE_WEAPON_R]=nil
    local old=#fired
    for i=1,20 do WeaponChangeCommonFunction();Update() end
    assert(lastEvent=='W_WeaponChange' and #fired==old,'aim waits for native weapon switch');tests=tests+1
    for i=1,35 do Update() end
    assert(fired[#fired]==9901000,'new right-hand weapon fires after switch');tests=tests+1
    -- Fire -> full body super must leave the cached finger selector first.
    pressed={};for i=1,40 do Update() end
    fp=8000;Update();Update();pressed={[ACTION_ARM_R1]=true};for i=1,8 do Update() end
    assert(lastEvent=='gesture:0:1');tests=tests+1
    effects[9900212]=true -- stale state is cleared before the next skill
    pressed[ACTION_ARM_L2]=true;Update()
    assert(lastEvent=='W_Idle' and not effects[9900212] and effects[9900211]);tests=tests+1
    local beforeSuper=#fired
    for i=1,20 do Update() end
    assert(lastEvent=='gesture:2:0' and #fired==beforeSuper,'fresh full-body entry precedes all beam emissions');tests=tests+1
    for i=1,20 do Update() end
    assert(effects[9900212] and fired[#fired]==9901301,'TAE confirmation unlocks native beam and head muzzle');tests=tests+1
    -- Toggle removes only the default god effect, keeping five-card protection.
    local godValue=0
    io={open=function(path)
        if string.find(path,'debug%-invincible') then return {read=function() return tostring(godValue) end,close=function() end} end
        return nil
    end}
    for i=1,5 do Update() end
    assert(not effects[9900001] and effects[9900000] and effects[9900211],'F9 off retains controller and super protection');tests=tests+1
    godValue=1;for i=1,5 do Update() end
    assert(effects[9900001],'F9 on restores only optional god effect');tests=tests+1
    pressed={};allowMarkers=false;beforeSuper=#fired;for i=1,20 do Update() end
    assert(#fired==beforeSuper and not effects[9900211],'lost animation stops beam and releases action');tests=tests+1
    allowMarkers=true;io=function() end;effects[9900000]=nil;pressed={};Update()
    effects[9900000]=true;falling=false;damaged=false;Update()
    for _,case in ipairs({{9903,9901004,9901104},{9904,9901003,9901103},{9905,9901002,9901102}}) do
        weaponCategory=case[1];pressed={};for i=1,45 do Update() end
        local old=#fired;pressed[ACTION_ARM_R1]=true
        for i=1,24 do Update() end
        if case[1]==9903 then assert(#fired==old,'charge holds until release');tests=tests+1 end
        pressed={};for i=1,8 do Update() end
        assert(fired[#fired]==case[2],'new weapon ordinary emitter follows equipped category');tests=tests+1
        for i=1,40 do Update() end
        if case[1]==9903 then
            pressed[ACTION_ARM_R1]=true;for i=1,75 do Update() end
            pressed={};for i=1,8 do Update() end
            assert(fired[#fired]==9901200,'full charge uses charged projectile');tests=tests+1
            for i=1,40 do Update() end
        end
        fp=1600;Update();Update();local cards=cardcount();old=#fired
        pressed[ACTION_ARM_R2]=true;for i=1,60 do Update() end
        assert(fired[#fired]==case[3] and #fired==old+1,'new EX emits once');tests=tests+1
        assert(cardcount()==cards-1,'new EX spends one card');tests=tests+1
    end
    pressed={};for i=1,80 do Update() end;weaponCategory=9903
    pressed={[ACTION_ARM_R1]=true};for i=1,16 do Update() end
    assert(effects[9900231] and not effects[9900230],'small native sphere appears while beginning charge');tests=tests+1
    for i=1,634 do Update() end
    assert(effects[9900230],'charged fingertip glow remains throughout long hold');tests=tests+1
    assert(not effects[9900231],'full sphere replaces small sphere instead of stacking');tests=tests+1
    local beforeRelease=#fired
    local originalNode=IsNodeActive;IsNodeActive=function() return FALSE end
    lastEvent='W_Idle';pressed={};Update()
    assert(#fired==beforeRelease,'release on expired gesture cannot shoot down');tests=tests+1
    IsNodeActive=originalNode;for i=1,9 do Update() end
    assert(fired[#fired]==9901200 and not effects[9900230],'recovered pose fires stored full charge and removes glow');tests=tests+1
    for i=1,40 do Update() end
    falling=false;pressed={[ACTION_ARM_L1]=true};Update()
    assert(lastEvent=='W_Jump_N' and effects[9900200],'ground LB immediately jumps with parry active');tests=tests+1
    for i=1,5 do Update() end
    assert(lastEvent=='gesture:1:0','ground parry transitions into full-body spin');tests=tests+1
    effects[9900910]=true;Update()
    assert(not effects[9900200],'jump parry success consumes active window');tests=tests+1
    print('HKS_ADAPTER_TESTS_OK '..tests)
    return tests
end
