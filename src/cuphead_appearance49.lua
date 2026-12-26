-- Player-only test: keep the original character Update and horse bytecode.
-- Neutral startup makes no Add/Clear calls. Only an explicit hotkey enables grading.
local CupheadAppearance49={timer=0,current=-1}
local function CupheadAppearanceStep49(dt,enabled)
    local s=CupheadAppearance49
    if not enabled then
        if s.current~=-1 then CupheadClear(s.current);s.current=-1 end
        return
    end
    s.timer=s.timer-dt
    if s.timer>0 then return end
    s.timer=.2
    local b,c=2,2
    if type(io)=='table' and type(io.open)=='function' and type(pcall)=='function' then
        pcall(function()
            local f=io.open('@ROOT@/reports/appearance49.txt','r')
            if not f then return end
            local value=f:read('*a');f:close()
            local x,y=string.match(value,'^AP49 ([0-6]) ([0-4])%s*$')
            if x and y then b=tonumber(x);c=tonumber(y) end
        end)
    end
    local wanted=(b==2 and c==2) and -1 or 9906000+b*5+c
    if wanted~=s.current then
        if s.current~=-1 then CupheadClear(s.current) end
        s.current=wanted
        CupheadTrace('appearance49 player brightness='..b..' colour='..c)
    end
    if wanted~=-1 then CupheadAdd(wanted) end
end
