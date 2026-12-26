-- FP is display-only. Actual HP-hit energy comes from the native cumulative counter.
local CupheadGauge59={id=nil,timer=0}
local function CupheadCardGauge59(dt,enabled)
    local active=enabled and env(GetHP)>0
    local rest=CupheadHas(9907110)
    local flask=CupheadHas(9907111)
    -- These are receipts from grace entry / committed native blue-flask use,
    -- never button presses or animation starts. A receipt is consumed once.
    if rest then CupheadClear(9907110) end
    if flask then CupheadClear(9907111) end
    if active then
        if rest then Cuphead.energy=Cuphead:cards()*15 end
        if flask then Cuphead:gain(15) end
        if rest or flask then CupheadHud(Cuphead:cards(),Cuphead.selected) end
    end
    local percent=math.min(99,math.max(0,math.floor((Cuphead.energy-Cuphead:cards()*15)*100/15)))
    local wanted=active and 9907000+percent or nil
    CupheadGauge59.timer=CupheadGauge59.timer-dt
    if wanted~=CupheadGauge59.id or (wanted and (CupheadGauge59.timer<=0 or not CupheadHas(wanted))) then
        if CupheadGauge59.id then CupheadClear(CupheadGauge59.id) end
        if wanted then CupheadAdd(wanted) end
        CupheadGauge59.id=wanted;CupheadGauge59.timer=.20
    end
end
