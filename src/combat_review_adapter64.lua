local function CupheadMultiplier64(category)
    for value=1,20 do
        if value~=4 and CupheadHas(9930000+category*32+value) then return value end
    end
    return 4
end
local function CupheadSnapshot64()
    local multipliers={}
    for i=0,17 do multipliers[#multipliers+1]=tostring(CupheadMultiplier64(i)/4) end
    local earned=0
    for _,boss in ipairs(CupheadCampaign.config.bosses) do
        if CupheadHas(boss.rewardMarker) then earned=earned+boss.reward end
    end
    local manual=0
    if CupheadHas(9905870) then
        for v=0,64 do if CupheadHas(9905800+v) then manual=v-32;break end end
    end
    local bases={0,2,4,6,8,10,12,13,14,15,16};local recommended=0
    for stage=0,10 do if CupheadHas(9905200+stage) then recommended=bases[stage+1];break end end
    if CupheadHas(9905402) then recommended=recommended+1 end
    if CupheadHas(9905405) then recommended=math.max(recommended,7+(CupheadHas(9905402) and 1 or 0)) end
    local name=(CupheadAmmo[Cuphead.selected] or {}).name or 'unknown'
    return table.concat({name,Flight.active and (Flight.mini and 'mini' or 'plane') or (env(IsOnMount)==TRUE and 'mounted' or 'ground'),
        tostring(CupheadCampaign.layers),tostring(recommended),tostring(earned),tostring(manual),
        table.concat(multipliers,','),CupheadHas(9970000) and '2' or '1',CupheadGod and '1' or '0',
        CupheadHas(9970001) and 'invincibility' or 'laser',tostring(CupheadCampaign.context),
        CupheadHas(9907400) and '2' or '1'},'\t')
end
local CupheadReviewSession64='session'
if type(os)=='table' and type(os.time)=='function' then CupheadReviewSession64=tostring(os.time()) end
local CupheadReview= CupheadReview64.new({
    level=function() return CupheadCampaign.layers end,
    multiplier=CupheadMultiplier64,
    victory=function() return CupheadHas(9970091) end,
    command=function(id) CupheadClear(id);CupheadAdd(id) end,
    keys=function()
        local values=nil
        if type(io)=='table' and type(io.open)=='function' then
            pcall(function()
                local f=io.open('@ROOT@/reports/combat-keys64.txt','r')
                if f then
                    local raw=f:read('*a');f:close();local t={}
                    for n in string.gmatch(raw,'%d+') do t[#t+1]=tonumber(n) end
                    if #t==4 then values=t end
                end
            end)
        end
        return values
    end,
    bosses=function()
        local result={}
        for slot=0,2 do
            local base=9972000+slot*40
            if CupheadHas(base+32) then
                local id=0
                for bit=0,31 do if CupheadHas(base+bit) then id=id+2^bit end end
                if id>0 then result[slot]=id end
            end
        end
        return result
    end,
    snapshot=CupheadSnapshot64,
    log=function(time,kind,detail,snapshot,bosses)
        if type(io)~='table' or type(io.open)~='function' then return end
        pcall(function()
            local f=io.open('@ROOT@/reports/boss-combat64.tsv','a')
            if not f then return end
            local ids={}
            for slot=0,2 do if bosses[slot] then ids[#ids+1]=tostring(slot)..':'..string.format('%.0f',bosses[slot]) end end
            f:write(CupheadReviewSession64..'\t'..string.format('%.3f',time)..'\t'..kind..'\t'..table.concat(ids,',')..'\t'..detail..'\t'..snapshot..'\n')
            f:close()
        end)
    end
})
CupheadRecord64=function(id) CupheadReview:shot(id) end
