-- Names verified against the native c0000 behavior graph, not animation guesses.
-- Native interactions own the body until their graph nodes have fully exited.
local CupheadNativeNodes46={
    'Event','EventHalfBlend','EventHalfBlend_Upper','EventTurn','EventGesture',
    'TalkEvent','TalkLoop','TalkOneShot','TalkSpecialIdle','TalkDamage','Bonfire',
    'Damage_NoThrowDef','GuardDamage',
}
local CupheadInputLatch46={}
local function CupheadNativeBusy46()
    if env(CheckForEventAnimPlaybackRequest)==TRUE then return true end
    local event=env(GetEventID)
    if type(event)=='number' and event>=0 then return true end
    for _,node in ipairs(CupheadNativeNodes46) do
        if IsNodeActive(node)==TRUE then return true end
    end
    return env(IsEquipmentMenuOpen)==TRUE
end
local function CupheadFilterInput46(input,busy)
    for _,key in ipairs({'fire','ex','super','dash','jump','parry','cycle','focus'}) do
        if busy and input[key] then CupheadInputLatch46[key]=true end
        if not input[key] then CupheadInputLatch46[key]=nil end
        if busy or CupheadInputLatch46[key] then input[key]=false end
    end
end
