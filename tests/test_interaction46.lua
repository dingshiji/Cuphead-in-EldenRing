-- Appended to the boundary mock, sharing its native input/state variables.
local interactionNode46=nil
local pendingEvent46=false
local oldEnv46=env
env=function(command,arg)
    if command==GetEventID then return -1 end
    if command==CheckForEventAnimPlaybackRequest then return pendingEvent46 and TRUE or FALSE end
    return oldEnv46(command,arg)
end
local oldNode46=IsNodeActive
IsNodeActive=function(...)
    for _,name in ipairs({...}) do if name==interactionNode46 then return TRUE end end
    return oldNode46(...)
end
function TestInteraction46()
    local checks=0
    local function check(x,msg) assert(x,msg);checks=checks+1 end
    for _,fps in ipairs({30,60,120}) do
        frameDt=1/fps
        for _,node in ipairs({'Event','EventHalfBlend','TalkEvent','TalkLoop','Bonfire','Damage_NoThrowDef'}) do
            effects[9900000]=nil;pressed={};interactionNode46=nil;Update()
            effects[9900000]=true;falling=false;Update();Update()
            interactionNode46=node;lastEvent='native:'..node
            local before=#fired;local jumps=nativeJumps
            pressed={[ACTION_ARM_CHANGE_STYLE]=true,[ACTION_ARM_SP_MOVE]=true,[ACTION_ARM_L1]=true,[ACTION_ARM_R1]=true}
            for i=1,fps do Update();ExecJump() end
            check(lastEvent=='native:'..node,'interaction owns body: '..node)
            check(nativeJumps==jumps and #fired==before,'blocked movement/fire: '..node)
            interactionNode46=nil;lastEvent='W_Idle'
            for i=1,10 do Update();ExecJump() end
            check(nativeJumps==jumps and #fired==before,'held inputs cannot replay after '..node)
            pressed={};Update();pressed[ACTION_ARM_CHANGE_STYLE]=true;Update()
            check(nativeJumps==jumps+1,'fresh jump works after '..node)
        end
        -- Interrupt a pending parry before its timeout callback can overwrite talk.
        pressed={};falling=false;for i=1,30 do Update() end
        pressed[ACTION_ARM_L1]=true;Update()
        interactionNode46='TalkLoop';lastEvent='native:talk';pressed={}
        for i=1,fps do Update() end
        check(lastEvent=='native:talk','parry timeout cannot reset dialogue pose')
        interactionNode46=nil;for i=1,20 do Update() end
        pendingEvent46=true;lastEvent='native:pending';pressed[ACTION_ARM_SP_MOVE]=true
        for i=1,10 do Update() end
        check(lastEvent=='native:pending','pending event request wins same-frame dash')
        pendingEvent46=false;pressed={};for i=1,20 do Update() end
    end
    return checks
end
function TestPlaneItem46()
    interactionNode46=nil;pendingEvent46=false;pressed={};falling=false
    effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
    -- The marker is delivered by native item use, not by an invalid animation ID.
    effects[9900500]=true;Update()
    assert(not effects[9900500],'consume native item receipt exactly once')
    for i=1,10 do effects[9900510]=true;Update() end
    assert(effects[9900501],'native item enters plane')
    interactionNode46='Event';lastEvent='native:fog';Update()
    assert(lastEvent=='native:fog' and not effects[9900501],'flight yields to fog without idle/jump event')
    effects[9900500]=true;Update()
    assert(not effects[9900500] and not effects[9900501],'item receipt during event is discarded')
    interactionNode46=nil;pressed={};Update()
    effects[9900500]=true;Update();for i=1,5 do effects[9900510]=true;Update() end
    pressed[ACTION_ARM_USE_ITEM]=true;Update()
    assert(not effects[9900501],'plane yields before native exit-item animation')
    pressed={};effects[9900500]=true;Update()
    for i=1,30 do Update() end
    assert(not effects[9900501],'exit-item receipt cannot toggle straight back into plane')
    return 6
end
