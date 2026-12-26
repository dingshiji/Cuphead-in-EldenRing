-- Cuphead revision 9.3. Native spells, full-body skill re-entry and F9 toggle.
local function CupheadHas(id) return env(GetSpEffectID,id)==TRUE end
local function CupheadMode() return CupheadHas(9900000) and env(IsCOMPlayer)==FALSE end
local function CupheadClear(id) act(ClearSpEffect,id) end
local function CupheadAdd(id) act(AddSpEffect,id) end
local CupheadAction=nil
local CupheadActionAir=false
local CupheadPendingPose=nil
local CupheadPoseDelay=0
local CupheadGod=false
local CupheadGodTimer=0
local CupheadMarkerSeen=false
local CupheadDashGesture=nil
local CupheadGun=false
local CupheadAimRetry=0
local CupheadTakeoff=0
local CupheadItemTime=0
local CupheadJumpHeld=false
local CupheadJumpBuffer=0
local CupheadLanding=0
local CupheadWasAir=false
local CupheadTraceTime=0
local CupheadRollTrace=0
local CupheadFpReady=false
local CupheadDebugTimer=0
local CupheadDebugSequence=nil
local function CupheadDebugEnergy(dt)
    CupheadDebugTimer=CupheadDebugTimer-dt
    if CupheadDebugTimer>0 then return false end
    CupheadDebugTimer=.05
    if type(io)~='table' or type(io.open)~='function' then return false end
    local success,changed=pcall(function()
        local f=io.open('@ROOT@/reports/debug-energy.txt','r')
        if not f then return false end
        local value=tonumber(f:read('*a'));f:close()
        if value==nil then return false end
        local old=CupheadDebugSequence;CupheadDebugSequence=value
        return old~=nil and value>old
    end)
    return success and changed
end
local function CupheadTrace(message)
    -- Some HKS runtimes omit Lua file IO; gameplay does not depend on it.
    -- Native HKS maps missing globals to a dummy function, rather than nil.
    if type(io)=='table' and type(io.open)=='function' and type(pcall)=='function' then
        pcall(function()
            local f=io.open('@ROOT@/reports/runtime-v3.log','a')
            if f then f:write(message..'\n');f:close() end
        end)
    end
end
local function CupheadPose(id,whole)
    SetVariable('GestureID',id)
    if whole then ExecEventHalfBlend(Event_GestureStart,ALLBODY)
    else
        -- A cosmetic aim refresh must not consume this frame's jump request.
        ExecEventHalfBlendNoReset(Event_GestureStart,UPPER)
    end
end
local function CupheadAir()
    if CupheadTakeoff>0 or (CupheadAction~=nil and CupheadActionAir) then return true end
    -- Animation effects can outlive the actual jump when an upper gesture blends.
    -- Collision-grounded state has priority over those stale animation markers.
    if env(IsTruelyLanding)==TRUE then return false end
    return env(IsFalling)==TRUE or CupheadHas(140) or CupheadHas(145)
end
local function CupheadJump()
    CupheadTakeoff=.30
    SetVariable('JumpAttackForm',0);SetVariable('JumpUseMotion_Bool',false)
    SetVariable('JumpMotion_Override',0.01);SetVariable('JumpAttack_Land',0)
    SetVariable('SwingPose',0);IS_ATTACKED_JUMPMAGIC=FALSE
    ExecEventAllBody('W_Jump_N')
end
local function CupheadCancel()
    CupheadAction=nil;CupheadActionAir=false;CupheadGun=false
    CupheadPendingPose=nil;CupheadPoseDelay=0;CupheadMarkerSeen=false
    CupheadDashGesture=nil
    CupheadTakeoff=0
    CupheadJumpBuffer=0;CupheadLanding=0;CupheadWasAir=false
    CupheadClear(9900200);CupheadClear(9900210);CupheadClear(9900211)
    CupheadClear(9900212);CupheadClear(9900213)
    CupheadClear(9900230);CupheadClear(9900231)
    act(SetMovementScaleMult,1)
end
local function CupheadBeginSkill(kind,gesture)
    -- GestureID is selected on state entry. Re-firing GestureStart while the
    -- finger gesture is active can leave its cached clip playing on both layers.
    -- Leave BOTH layers first, then enter the requested one-shot on a later frame.
    CupheadCancel();CupheadAction=kind;CupheadActionAir=true
    if GetVariable('IsLockon')==true then act(TurnToLockonTargetImmediately,0) end
    -- The authored clip supplies vertical root motion; a neutral bridge avoids
    -- inheriting the directional jump impulse while a stick is held.
    ExecEventAllBody('W_Idle');CupheadTakeoff=.10
    CupheadPendingPose=gesture;CupheadPoseDelay=.10
    if kind=='super' then CupheadAdd(9900211) end
    CupheadTrace(kind..' takeoff; awaiting full body gesture '..gesture)
end
local function CupheadFinish(air)
    CupheadCancel()
    if air then ExecEventNoReset('W_Jump_Loop')
    elseif MoveStart(ALLBODY,Event_Move,FALSE)~=TRUE then ExecEventNoReset('W_Idle') end
end
local CupheadHudCards=nil
local function CupheadHud(cards,selected)
    local rebuild=CupheadHudCards~=cards
    for slot=0,4 do
        local empty=9902000+slot*2
        local wanted=slot<cards and empty+1 or empty
        if not CupheadHas(wanted) then rebuild=true end
    end
    if rebuild then
        -- Native status icons are ordered by insertion. Replacing a single
        -- icon moves that card to the end of the row: rebuild all five together.
        for id=9902000,9902009 do CupheadClear(id) end
        for slot=0,4 do CupheadAdd(9902000+slot*2+(slot<cards and 1 or 0)) end
        CupheadHudCards=cards
    end
    -- Remove the old letter tiles (P = Peashooter). Ammo cycling still works.
    for id=9902100,9902108 do if CupheadHas(id) then CupheadClear(id) end end
end
local function CupheadHideHud()
    CupheadHudCards=nil
    for i=9902000,9902009 do CupheadClear(i) end
    for i=9902100,9902108 do CupheadClear(i) end
end
local Cuphead=CupheadController.new({
    cancel=CupheadCancel,hud=CupheadHud,hide=CupheadHideHud,
    aim=function(active)
        CupheadGun=active
        if active then CupheadPose(0,false);CupheadAimRetry=.12
        elseif not CupheadAction and CupheadTakeoff<=0 and CupheadLanding<=0 then
            local air=CupheadAir()
            if air then ExecEventNoReset('W_Jump_Loop')
            elseif GetLocomotionState()==PLAYER_STATE_MOVE then ExecEventHalfBlendNoReset(Event_Move,UPPER)
            else ExecEventNoReset('W_Idle') end
        end
    end,
    chargeCue=function(active)
        CupheadClear(9900230);CupheadClear(9900231)
        if active==true then CupheadAdd(9900230);CupheadTrace('charge ready')
        elseif active=='charging' then CupheadAdd(9900231) end
    end,
    emit=function(id)
        if id==9901104 then CupheadTrace('charge ex released') end
        if GetVariable('IsLockon')==true then act(TurnToLockonTargetImmediately,0) end
        local variants=type(CupheadDamageVariants)=='table' and CupheadDamageVariants[id]
        if variants then
            local roll=math.random(1,#variants)
            local effects=variants[roll]
            if CupheadRollTrace<=0 then
                CupheadTrace('damage roll logical='..id..' percent='..(68+2*roll)..' emitter='..effects[1])
                CupheadRollTrace=.5
            end
            for _,effect in ipairs(effects) do CupheadClear(effect);CupheadAdd(effect) end
            if id==9901300 then CupheadClear(9901301);CupheadAdd(9901301) end
            return
        end
        if id==9901001 then
            for effect=9901140,9901148 do CupheadClear(effect);CupheadAdd(effect) end
            return
        end
        if id==9901101 then
            for effect=9901120,9901133 do CupheadClear(effect);CupheadAdd(effect) end
            CupheadTrace('spread 14 way -15');return
        end
        CupheadClear(id);CupheadAdd(id)
        if id==9901300 then CupheadClear(9901301);CupheadAdd(9901301) end
    end,
    denied=function(which)
        local id=which=='super' and 9900221 or 9900220
        CupheadClear(id);CupheadAdd(id);CupheadTrace('insufficient '..which)
    end,
    parryStart=function(air)
        CupheadCancel();CupheadClear(9900910);CupheadAction='parry';CupheadActionAir=true
        if not air then CupheadJump() else ExecEventAllBody('W_Jump_Loop') end
        CupheadPendingPose=1;CupheadPoseDelay=.06;CupheadTakeoff=.06
        CupheadAdd(9900200);CupheadTrace('parry start window=0.65 fresh contact required')
    end,
    parryEnd=function() CupheadFinish(CupheadActionAir) end,
    parrySuccess=function()
        CupheadTrace('pink parry +15');CupheadClear(9900910)
        CupheadClear(9900920);CupheadAdd(9900920)
        CupheadCancel();CupheadAdd(9900201);CupheadJump()
    end,
    dashStart=function(air)
        -- Clear queued parry/skill entry as well as the cached finger gesture.
        CupheadCancel();CupheadAction='dash';CupheadActionAir=air
        local angle=0
        if GetVariable('MoveSpeedLevel')>.2 then angle=GetVariable('MoveAngle') end
        local gesture=3
        if GetVariable('IsLockon')==true then
            act(TurnToLockonTargetImmediately,0)
            if angle>=45 and angle<135 then gesture=7
            elseif angle<=-45 and angle>-135 then gesture=6
            elseif math.abs(angle)>=135 then gesture=4 end
        else act(FaceDirection,angle) end
        ExecEventAllBody(air and 'W_Jump_Loop' or 'W_Idle')
        CupheadDashGesture=gesture;CupheadPendingPose=gesture;CupheadPoseDelay=.04
        CupheadTakeoff=air and .04 or 0
        act(SetMovementScaleMult,1);CupheadAdd(9900210)
        CupheadTrace('dash start air='..tostring(air)..' angle='..tostring(angle)..' gesture='..gesture)
    end,
    dashTick=function() act(SetMovementScaleMult,1) end,
    dashEnd=function() CupheadTrace('dash end');CupheadFinish(CupheadActionAir) end,
    superStart=function()
        CupheadBeginSkill('super',2)
    end,
    exStart=function() CupheadBeginSkill('ex',8) end,
    actionFailed=function(which) CupheadTrace(which..' animation missing; cards retained') end,
    hover=function() end, -- TAE flag 27 disables gravity throughout the beam clip.
},CupheadAmmo)

local OriginalJump=ExecJump
function ExecJump(...)
    if not CupheadMode() then return OriginalJump(...) end
    if CupheadAction or CupheadAir() or CupheadLanding>0 then return FALSE end
    local result=OriginalJump(CupheadJumpBuffer>0 and TRUE or FALSE)
    if result==TRUE then
        -- Preserve native stamina, jump direction and impulse. Let takeoff finish
        -- before resuming the upper-body finger pose, even while fire is held.
        CupheadTakeoff=.30;CupheadAimRetry=.30;CupheadGun=false;CupheadItemTime=0;CupheadJumpBuffer=0
        Cuphead.aiming=false
        CupheadTrace('native jump start locked='..tostring(GetVariable('IsLockon')))
    end
    return result
end
local function CupheadYieldItem()
    CupheadGun=false;Cuphead.aiming=false;Cuphead.pendingEx=nil;Cuphead.aimHold=0
    Cuphead.charge=0;Cuphead:chargeCue(false)
    CupheadItemTime=.20
end
local OriginalItem=ExecItem
function ExecItem(...)
    if CupheadMode() and CupheadAction then return FALSE end
    local result=OriginalItem(...)
    if result==TRUE and CupheadMode() then CupheadYieldItem();CupheadTrace('native item start') end
    return result
end
local OriginalWeaponChange=ExecWeaponChange
function ExecWeaponChange(...)
    if CupheadMode() and CupheadAction then return FALSE end
    local result=OriginalWeaponChange(...)
    if result==TRUE and CupheadMode() then
        CupheadYieldItem();CupheadItemTime=.45;CupheadTrace('native right weapon switch')
    end
    return result
end
for _,name in ipairs({'ItemCommonFunction','StealthItemCommonFunction','QuickItemCommonFunction','WeaponChangeCommonFunction'}) do
    local original=_G[name]
    _G[name]=function(...)
        if CupheadMode() then CupheadYieldItem() end
        return original(...)
    end
end
local OriginalFallStart=ExecFallStart
function ExecFallStart(...)
    if CupheadAction and CupheadMode() then return FALSE end
    return OriginalFallStart(...)
end
local OriginalGestureUpdate=GestureStart_Upper_onUpdate
function GestureStart_Upper_onUpdate()
    if CupheadMode() and CupheadAction then
        -- A pink contact may be marked as a hit even when its HP damage is zero.
        -- Let the controller consume it before the generic damage transition.
        if CupheadAction=='parry' and Cuphead.parry>0 and CupheadHas(9900910)
            and env(GetHP)>0 and env(IsBeingThrown)~=TRUE then return end
        if ExecPassiveAction(FALSE,FALL_TYPE_DEFAULT,FALSE)==TRUE then
            CupheadCancel();Cuphead.dash=0;Cuphead.parry=0;Cuphead.parryMotion=0
            Cuphead.super=-1;Cuphead.aiming=false;Cuphead.pendingEx=nil
            Cuphead.ex=0;Cuphead.exActive=false
        end
        return
    end
    if CupheadMode() and (CupheadTakeoff>0 or CupheadLanding>0 or (CupheadGun and CupheadAir())) then
        -- GetHalfBlendInfo only recognizes idle/move/turn, not an airborne lower
        -- body. Its MoveStart/fall branch can replace the native jump underneath
        -- a finger pose. Let the native lower jump/landing nodes finish instead.
        return
    end
    -- Preserve native jumping, items, and lower-body start/stop while aiming.
    return OriginalGestureUpdate()
end
local OriginalUpdate=Update
function Update()
    local dt=env(ObtainedDT)/1000
    CupheadRollTrace=math.max(0,CupheadRollTrace-dt)
    CupheadTakeoff=math.max(0,CupheadTakeoff-dt)
    CupheadItemTime=math.max(0,CupheadItemTime-dt)
    CupheadJumpBuffer=math.max(0,CupheadJumpBuffer-dt)
    CupheadLanding=math.max(0,CupheadLanding-dt)
    local function held(button)
        return env(ActionDuration,button)>0 or env(ActionRequest,button)==TRUE
    end
    local input={fire=held(ACTION_ARM_R1) or held(ACTION_ARM_MAGIC_R),
        ex=held(ACTION_ARM_R2),super=held(ACTION_ARM_L2),parry=held(ACTION_ARM_L1),
        dash=held(ACTION_ARM_SP_MOVE),jump=held(ACTION_ARM_CHANGE_STYLE),
        cycle=held(ACTION_ARM_CHANGE_WEAPON_R),focus=held(ACTION_ARM_ACTION)}
    local jumpEdge=input.jump and not CupheadJumpHeld;CupheadJumpHeld=input.jump
    if jumpEdge then CupheadJumpBuffer=.20 end
    OriginalUpdate()
    local enabled=CupheadMode()
    CupheadGodTimer=CupheadGodTimer-dt
    if CupheadGodTimer<=0 then
        CupheadGodTimer=.05
        if type(io)=='table' and type(io.open)=='function' then
            pcall(function()
                local f=io.open('@ROOT@/reports/debug-invincible.txt','r')
                if f then
                    local value=tonumber(f:read('*a'));f:close()
                    if value==0 or value==1 then CupheadGod=value==1 end
                end
            end)
        end
        if enabled and CupheadGod and not CupheadHas(9900001) then
            CupheadAdd(9900001);CupheadTrace('invincible on')
        elseif (not enabled or not CupheadGod) and CupheadHas(9900001) then
            CupheadClear(9900001);CupheadTrace('invincible off')
        end
    end
    local fp=env(GetFP)
    local hits=0
    if enabled and type(fp)=='number' then
        if not Cuphead.enabled then
            CupheadFpReady=false;CupheadClear(9900902);CupheadAdd(9900902)
        elseif fp<=0 then CupheadFpReady=true
        elseif CupheadFpReady then
            hits=math.floor(fp);CupheadFpReady=false
            CupheadClear(9900902);CupheadAdd(9900902)
            CupheadTrace('hit receipt +'..tostring(hits))
        end
    end
    local debugEnergy=CupheadDebugEnergy(dt)
    local air=CupheadAir()
    local blocked=env(IsOnMount)==TRUE or env(IsBeingThrown)==TRUE
        or env(IsOnLadder)==TRUE or env(IsEquipmentMenuOpen)==TRUE
        or (env(HasReceivedAnyDamage)==TRUE and not (CupheadHas(9900910) and CupheadHas(9900200)))
    if enabled and not blocked and env(GetHP)>0 then
        if not Cuphead.enabled then Cuphead:reset();Cuphead.enabled=true;if jumpEdge then CupheadJumpBuffer=.20 end end
        if CupheadWasAir and not air and not CupheadAction then
            CupheadLanding=.12;CupheadGun=false;Cuphead.aiming=false
            SetVariable('JumpAttackForm',0);SetVariable('JumpAttack_Land',0);SetVariable('SwingPose',0)
            ExecEventNoReset('W_Jump_Land_N');CupheadTrace('physical landing')
        end
        if CupheadJumpBuffer>0 and not air and not input.dash and not CupheadAction and CupheadItemTime<=0 then ExecJump() end
        if GetVariable('IsLockon')==true and not CupheadAction and CupheadItemTime<=0 then act(TurnToLockonTargetImmediately,0) end
    end
    CupheadWasAir=air
    if jumpEdge and enabled then
        CupheadTrace('jump input air='..tostring(air)..' grounded='..tostring(env(IsTruelyLanding)==TRUE)..' stamina='..tostring(env(GetStamina))..' buffered='..tostring(CupheadJumpBuffer>0))
    end
    input.enabled=enabled;input.alive=env(GetHP)>0;input.air=air or CupheadTakeoff>0
    input.blocked=blocked or CupheadItemTime>0;input.takeoff=CupheadTakeoff>0 or CupheadLanding>0
    local category=env(GetEquipWeaponSpecialCategoryNumber,HAND_RIGHT)
    local selected=type(category)=='number' and category-9899 or 0
    input.selected=selected
    if selected<1 or selected>#CupheadAmmo then input.fire=false;input.ex=false end
    input.hit=hits>0;input.hitCount=hits
    -- Native FP receipts encode one tenth of an original Cuphead damage point.
    -- One card is 160 damage; retain the controller's 15-tick card representation.
    input.hitEnergy=hits*15/1600;input.pink=CupheadHas(9900910)
    input.debugEnergy=debugEnergy
    if enabled and CupheadPendingPose and not blocked then
        CupheadPoseDelay=CupheadPoseDelay-dt
        if CupheadPoseDelay<=0 then
            CupheadPose(CupheadPendingPose,true)
            CupheadTrace('full body skill gesture entered '..CupheadPendingPose)
            CupheadPendingPose=nil;CupheadTakeoff=0
        end
    end
    input.superReady=CupheadAction=='super' and not CupheadPendingPose and CupheadHas(9900212)
    input.exReady=CupheadAction=='ex' and not CupheadPendingPose and CupheadHas(9900213)
    input.dashReady=false
    if CupheadAction=='dash' and not CupheadPendingPose then
        if CupheadDashGesture==3 then input.dashReady=IsNodeActive('Gesture_003_OneShot')==TRUE
        elseif CupheadDashGesture==4 then input.dashReady=IsNodeActive('Gesture_004_Oneshot00','Gesture_004_Oneshot01')==TRUE
        elseif CupheadDashGesture==6 then input.dashReady=IsNodeActive('Gesture_006_Oneshot00','Gesture_006_Oneshot01')==TRUE
        elseif CupheadDashGesture==7 then input.dashReady=IsNodeActive('Gesture_007_Oneshot00','Gesture_007_Oneshot01')==TRUE end
    end
    if CupheadAction and (input.superReady or input.exReady) and not CupheadMarkerSeen then
        CupheadMarkerSeen=true;CupheadTrace(CupheadAction..' animation TAE confirmed')
    end
    if enabled and debugEnergy then CupheadTrace('debug F8 +15') end
    CupheadAimRetry=math.max(0,CupheadAimRetry-dt)
    if enabled and CupheadGun and not blocked and CupheadTakeoff<=0 and CupheadLanding<=0 and CupheadAimRetry<=0
        and IsNodeActive('Gesture_000_Oneshot01','Gesture_000_Oneshot00')~=TRUE then
        CupheadPose(0,false);CupheadAimRetry=.12;Cuphead.aimReady=.08
    end
    -- Gate BEFORE emitting: a release during a node transition keeps its stored
    -- charge until the finger pose has actually re-entered and blended in.
    input.aimAvailable=not CupheadGun or IsNodeActive('Gesture_000_Oneshot01','Gesture_000_Oneshot00')==TRUE
    Cuphead:step(dt,input)
    CupheadTraceTime=CupheadTraceTime+dt
    if CupheadTraceTime>=1 then
        CupheadTraceTime=0
        CupheadTrace('enabled='..tostring(enabled)..' energy='..Cuphead.energy..' air='..tostring(air)..' action='..tostring(CupheadAction)..' weapon='..tostring(category)..' fp='..tostring(fp))
    end
end
-- Retain native movement, jumps, interactions and incoming damage.
-- The Cuphead controller owns the attack, skill, parry and weapon-cycle buttons.
for _,name in ipairs({'ExecAttack','ExecMagic','ExecJumpMagic','ExecEvasion','ExecGuard','ExecArtsStance','ExecGesture'}) do
    local original=_G[name]
    _G[name]=function(...)
        if CupheadMode() then return FALSE end
        return original(...)
    end
end
