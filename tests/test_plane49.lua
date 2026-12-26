-- Appended to the interaction mock so these variables share its lexical scope.
function TestPlaneItem49()
    local n=0
    local function check(v,msg) assert(v,msg);n=n+1 end
    interactionNode46=nil;pendingEvent46=false;pressed={};falling=false
    effects[9900000]=nil;Update();effects[9900000]=true;Update();Update()
    effects[49501]=true;pressed[ACTION_ARM_USE_ITEM]=true;Update()
    check(not effects[49501],'receipt consumed')
    for i=1,10 do effects[9900510]=true;Update() end
    check(effects[9900501],'same held item press cannot immediately exit plane')
    pressed={};Update()
    interactionNode46='Event';lastEvent='native:fog';Update()
    check(lastEvent=='native:fog' and not effects[9900501],'flight yields to fog')
    effects[49501]=true;Update();interactionNode46=nil;Update()
    check(not effects[9900501],'receipt during fog must not launch afterward')
    effects[49501]=true;Update();for i=1,5 do effects[9900510]=true;Update() end
    check(effects[9900501],'fresh receipt starts again')
    pressed[ACTION_ARM_USE_ITEM]=true;Update()
    check(not effects[9900501],'using item exits native flight first')
    pressed={};effects[49501]=true;Update()
    for i=1,30 do Update() end
    check(not effects[9900501],'exit receipt cannot relaunch')
    return n
end
