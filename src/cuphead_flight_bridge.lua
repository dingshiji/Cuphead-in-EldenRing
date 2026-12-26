-- Included inside cuphead_hks.lua's lexical scope, after the ground controller.
local FlightPending=nil
local FlightPoseDelay=0
local FlightItemHeld=false
local FlightSuperVisual='off'
local function FlightVisual(mini)
    local selected=FlightSuperVisual=='bomb' and 9900503 or FlightSuperVisual=='explosion' and 9900504 or mini and 9900502 or 9900501
    for _,id in ipairs({9900501,9900502,9900503,9900504}) do
        if id~=selected then CupheadClear(id) end
    end
    local head=selected+4
    for _,id in ipairs({9900505,9900506,9900507,9900508}) do
        if id~=head then CupheadClear(id) end
    end
    if not CupheadHas(selected) then CupheadAdd(selected) end
    if not CupheadHas(head) then CupheadAdd(head) end
    CupheadAdd(9900511)
end
local Flight= CupheadFlightController.new({
    log=CupheadTrace,
    enter=function()
        CupheadCancel();Cuphead.aiming=false;Cuphead.pendingEx=nil;Cuphead.ex=0
        Cuphead.super=-1;Cuphead.dash=0;Cuphead.parry=0;Cuphead.charge=0
        CupheadAction='flight';CupheadActionAir=true;ExecEventAllBody('W_Idle')
    end,
    leave=function(reason)
        FlightPending=nil;FlightPoseDelay=0
        FlightSuperVisual='off'
        for _,id in ipairs({9900501,9900502,9900503,9900504,9900505,9900506,9900507,9900508,9900510,9900200,9900201,9900211,9900521,9900910}) do CupheadClear(id) end
        act(SetMovementScaleMult,1)
        CupheadCancel();CupheadAdd(9900511)
        if env(GetHP)>0 and env(IsOnMount)~=TRUE and env(IsBeingThrown)~=TRUE and env(IsOnLadder)~=TRUE then
            ExecEventAllBody(env(IsTruelyLanding)==TRUE and 'W_Idle' or 'W_Jump_Loop')
        end
        CupheadTrace(reason)
    end,
    energy=function() return Cuphead.energy end,
    addEnergy=function(value) Cuphead.energy=math.min(75,math.max(0,Cuphead.energy+value)) end,
    hud=function() CupheadHud(math.floor(Cuphead.energy/15),1) end,
    visual=FlightVisual,
    superVisual=function(state)
        FlightSuperVisual=state
        if state=='bomb' then CupheadClear(9900521) end
        FlightVisual(false)
    end,
    motion=function(id)
        -- Re-enter both layers so the behavior graph selects the new GestureID.
        CupheadClear(9900510);ExecEventAllBody('W_Idle')
        FlightPending=id;FlightPoseDelay=.025
    end,
    speed=function(scale) act(SetMovementScaleMult,scale) end,
    emit=function(id) CupheadClear(id);CupheadAdd(id) end,
    parry=function(active)
        CupheadClear(9900200)
        if active then CupheadClear(9900910);CupheadAdd(9900200);ExecEventAllBody('W_Idle');FlightPending=1;FlightPoseDelay=.025 end
    end,
    parrySuccess=function()
        CupheadClear(9900910);CupheadClear(9900920);CupheadAdd(9900920)
        CupheadClear(9900201);CupheadAdd(9900201)
        CupheadTrace('pink parry +15')
    end,
    superGuard=function(active) if active then CupheadAdd(9900211) else CupheadClear(9900211) end end,
})
local function FlightItem()
    if not CupheadMode() then return false end
    if env(ActionRequest,ACTION_ARM_USE_ITEM)~=TRUE then FlightItemHeld=false;return false end
    if FlightItemHeld then return Flight.active end
    act(UseItemDecision)
    if env(GetItemAnimType)~=254 then return Flight.active end
    FlightItemHeld=true
    local allowed=env(GetHP)>0 and env(IsOnMount)~=TRUE and env(IsBeingThrown)~=TRUE and env(IsOnLadder)~=TRUE
    if not Flight.active and CupheadAction then allowed=false end
    Flight:toggle(allowed);ResetRequest();return true
end
local function FlightStep(dt,input,enabled,hits,debugEnergy)
    if Flight.active then FlightItem() end
    if not Flight.active then return false end
    if FlightPending then
        FlightPoseDelay=FlightPoseDelay-dt
        if FlightPoseDelay<=0 then CupheadPose(FlightPending,true);FlightPending=nil end
    end
    local angle=GetVariable('MoveAngle')
    if GetVariable('IsLockon')==true then act(TurnToLockonTargetImmediately,0)
    elseif GetVariable('MoveSpeedLevel')>.2 then act(FaceDirection,angle);angle=0 end
    return Flight:step(dt,{enabled=enabled,alive=env(GetHP)>0,mounted=env(IsOnMount)==TRUE,
        thrown=env(IsBeingThrown)==TRUE,ladder=env(IsOnLadder)==TRUE,
        menu=env(IsEquipmentMenuOpen)==TRUE,damaged=env(HasReceivedAnyDamage)==TRUE and not CupheadHas(9900910),
        grounded=env(IsTruelyLanding)==TRUE,ready=not FlightPending and CupheadHas(9900510),
        hitEnergy=hits*15/1600,debugEnergy=debugEnergy,pink=CupheadHas(9900910),superContact=CupheadHas(9900521),
        move=GetVariable('MoveSpeedLevel'),angle=angle,up=input.focus,down=input.jump,
        shrink=input.dash,fire=input.fire,ex=input.ex,super=input.super,parry=input.parry,cycle=input.cycle})
end
local FlightOriginalGestureCommon=GestureCommonFunction
function GestureCommonFunction(...)
    if Flight.active then return TRUE end
    return FlightOriginalGestureCommon(...)
end
