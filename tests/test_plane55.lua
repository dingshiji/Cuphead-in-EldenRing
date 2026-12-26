-- Native boundary regressions. This models input consumption and the actual
-- separation between native GestureStart and GestureLoopStart selectors.
Event_GestureLoopStart={'W_GestureLoopStart'}
local loops51={[5]=true,[54]=true,[80]=true,[90]=true,[91]=true,[92]=true}
local consumeItem51=false
local nativeFrame51=Update
function Update()
    nativeFrame51()
    if consumeItem51 then pressed[ACTION_ARM_USE_ITEM]=nil end
end
local nativeEnv51=env
function env(command,arg)
    if command==DoesAnimExist then return loops51[(arg-80001)/10] and TRUE or FALSE end
    return nativeEnv51(command,arg)
end
local nativeBlend51=ExecEventHalfBlend
local wrongFamily51=0
function ExecEventHalfBlend(e,layer)
    local loop=loops51[variables.GestureID] or false
    if layer==ALLBODY and loop and e~=Event_GestureLoopStart then
        wrongFamily51=wrongFamily51+1
        return -- Native selector has no such child: old clip may remain active.
    end
    nativeBlend51(e,layer)
end
function GestureLoopStart_Upper_onUpdate() nativeRolling=nativeRolling+1 end
function GestureLoop_Upper_onUpdate() nativeRolling=nativeRolling+1 end
function GestureLoopEnd_Upper_onUpdate() nativeRolling=nativeRolling+1 end
function GestureLoopCommonFunction() return FALSE end
local turnCalls51=0
local addModels51=0
local nativeAct51=act
function act(command,...)
    if command==TurnToLockonTargetImmediately then turnCalls51=turnCalls51+1 end
    local a={...}
    if command==AddSpEffect and a[1] and a[1]>=9900501 and a[1]<=9900504 then addModels51=addModels51+1 end
    return nativeAct51(command,...)
end
function TestPlane55()
    local n=0
    local function check(v,msg) assert(v,msg);n=n+1 end
    for _,fps in ipairs({30,60,120}) do
        frameDt=1/fps;interactionNode46=nil;pendingEvent46=false;pressed={};falling=false
        variables.MoveAngle=0;variables.MoveSpeedLevel=0;variables.IsLockon=false
        effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
        effects[49501]=true;pressed[ACTION_ARM_USE_ITEM]=true;Update()
        local function frames(seconds)
            for i=1,math.ceil(seconds*fps) do effects[9900510]=true;Update() end
        end
        frames(.5);check(effects[9900501],'entry item remains a plane while held')
        pressed={};frames(.2)
        -- Native one-shot direction then pure vertical must replace it.
        variables.IsLockon=true;variables.MoveSpeedLevel=1;variables.MoveAngle=90
        frames(.3);check(lastEvent=='gesture:21:0','locked lateral flight clip')
        local turns=turnCalls51;frames(.5)
        check(turnCalls51==turns,'no repeated snap competing with native yaw')
        variables.MoveSpeedLevel=0;pressed={[ACTION_ARM_ACTION]=true};frames(.3)
        check(lastEvent=='gesture:91:0','A enters native loop family for pure rise')
        pressed={[ACTION_ARM_CHANGE_STYLE]=true};frames(.3)
        check(lastEvent=='gesture:92:0','Y enters native loop family for pure descent')
        check(wrongFamily51==0,'no missing native animation selector slots')
        local rolls=nativeRolling;GestureLoopStart_Upper_onUpdate();GestureLoop_Upper_onUpdate()
        check(nativeRolling==rolls,'native gesture interrupts cannot replace flight loops')
        local loads=addModels51;pressed={};frames(1)
        check(loads>0 and addModels51==loads,'stable form must not repeatedly reload its model')
        -- Simulate native ResetRequest before the custom post-update adapter.
        consumeItem51=true;pressed[ACTION_ARM_USE_ITEM]=true;Update();consumeItem51=false
        check(not effects[9900501],'captured item press exits even when native update consumes it')
        effects[49501]=true;frames(.2)
        check(not effects[9900501],'late native receipt cannot re-enter after exit')
        variables.MoveSpeedLevel=1;variables.MoveAngle=90;variables.IsLockon=true
        local groundTurns=turnCalls51;pressed={[ACTION_ARM_R1]=true};frames(.7)
        check(turnCalls51==groundTurns,'locked lateral ground fire does not snap yaw repeatedly')
        pressed={};frames(.3)
    end
    return n
end
