from pathlib import Path
import hashlib,json
from lupa.lua51 import LuaRuntime
P=Path(__file__).resolve().parents[1];W=P/'work/feedback72/package'
for root,output in [(P/'campaign-build',W),(P/'boss-presets-current/runtime',P/'work/feedback72/boss-package/runtime')]:
 path=root/'mod/action/script/c0000.hks';s=path.read_text('utf8')
 anchor='local function CupheadMode() return CupheadHas(9900000) and env(IsCOMPlayer)==FALSE end'
 assert s.count(anchor)==1
 s=s.replace(anchor,anchor+'''
-- Character identity controls progression/appearance; weapon ownership controls combat.
local function CupheadWeaponMode72()
    if not CupheadMode() then return false end
    if env(GetWeaponSwitchState)==HAND_LEFT_BOTH then return false end
    local category=env(GetEquipWeaponSpecialCategoryNumber,HAND_RIGHT)
    return type(category)=='number' and category>=9900 and category<=9905
end
''')
 # These are the ground action adapters, not identity/plane ownership checks.
 start=s.index('local OriginalJump=ExecJump');end=s.index('-- Pure controller for combat telemetry',start)
 s=s[:start]+s[start:end].replace('CupheadMode()','CupheadWeaponMode72()')+s[end:]
 anchor="        if CupheadMode() then return FALSE end"
 assert s.count(anchor)==1
 s=s.replace(anchor,"        if Flight.active or CupheadWeaponMode72() then return FALSE end")
 anchor='local OriginalUpdate=Update'
 s=s.replace(anchor,'local CupheadGroundOwned72=false\n'+anchor)
 anchor='    OriginalUpdate()\n'
 assert s.count(anchor)==1
 s=s.replace(anchor,'''    local groundOwned72=CupheadWeaponMode72()
    if groundOwned72~=CupheadGroundOwned72 and not Flight.active then
        local energy,selected=Cuphead.energy,Cuphead.selected
        Cuphead:reset();Cuphead.energy=energy;Cuphead.selected=selected
        Cuphead.enabled=CupheadMode()
        CupheadJumpBuffer=0;CupheadTakeoff=0;CupheadLanding=0;CupheadWasAir=false
        Cuphead.previous={}
        for k,v in pairs(input) do Cuphead.previous[k]=v end
    end
    CupheadGroundOwned72=groundOwned72
    if not groundOwned72 then CupheadJumpBuffer=0 end
    OriginalUpdate()
''')
 anchor='    local air=CupheadAir()\n\n    local mounted=env(IsOnMount)==TRUE'
 assert s.count(anchor)==1
 s=s.replace(anchor,'''    if enabled and not CupheadWeaponMode72() then
        -- Keep cards, appearance, progression and plane item, but release native combat/FP.
        if hits>0 then Cuphead:gain(hits*15/1600) end
        if debugEnergy then Cuphead:gain(15) end
        CupheadCardGauge59(dt,false)
        CupheadHud(Cuphead:cards(),Cuphead.selected)
        CupheadJumpBuffer=0
        return
    end
'''+anchor)
 LuaRuntime().execute('assert(loadstring(...))',s)
 dest=output/'mod/action/script/c0000.hks';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(s,'utf8')
print('ACTIONS72_STAGED: ground/native weapon routing; native69, horse71, saves unchanged.')
