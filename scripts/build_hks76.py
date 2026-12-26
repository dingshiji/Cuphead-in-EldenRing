"""Patch each installed branch independently; never reset numerical/save state."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import struct,json
P=Path(__file__).resolve().parents[1];W=P/'work/feedback76'
for root,out in [('campaign-build','package'),('balance75-build','balance-package'),('boss-presets-current/runtime','boss-package/runtime')]:
 s=(P/root/'mod/action/script/c0000.hks').read_text('utf8')
 if root=='balance75-build':s=s.replace("CupheadReviewSession64='balance75:'","CupheadReviewSession64='balance75r76:'")
 assert s.count('9973250+id-9900501')==3
 s=s.replace('9973250+id-9900501','9973250+(id-9900501)')
 anchor="        FlightSuperVisual='off'"
 assert s.count(anchor)==1
 s=s.replace(anchor,anchor+'''
        -- Restore the selected human before removing the aircraft transform.
        -- Never expose the underlying Cuphead equipment during Mugman's exit.
        local mug=CupheadHas(9973200)
        CupheadClear(mug and 9973000 or 9973210)
        CupheadClear(mug and 9973001 or 9973211)
        CupheadAdd(mug and 9973210 or 9973000)
        CupheadAdd(mug and 9973211 or 9973001)
''')
 anchor='local OriginalJump=ExecJump'
 assert s.count(anchor)==1
 s=s.replace(anchor,'''-- Flight owns locomotion even in the short W_Idle gesture-change bridge.
-- B is mini boost, not native sprint. Native SpeedUpdate cancels lock-on yaw
-- when the stick exceeds 1.1; that fights our target-facing strafe each frame.
local FlightNativeSpeed76=SpeedUpdate
function SpeedUpdate(...)
    if Flight.active and not CupheadNativeBusy46() then
        SetVariable('MoveSpeedIndex',0)
        SetVariable('MoveSpeedIndexBLR',0)
        SetVariable('ToggleDash',0)
        return
    end
    return FlightNativeSpeed76(...)
end
for _,name in ipairs({'Idle_onUpdate','Move_onUpdate','MoveNoSync_onUpdate','Move_Upper_onUpdate'}) do
    local original=_G[name]
    _G[name]=function(...)
        if Flight.active and not CupheadNativeBusy46() then return end
        return original(...)
    end
end
'''+anchor)
 LuaRuntime().execute('assert(loadstring(...))',s)
 dst=W/out/'mod/action/script/c0000.hks';dst.parent.mkdir(parents=True,exist_ok=True);dst.write_text(s,'utf8')
f=lambda x:struct.unpack('<f',struct.pack('<f',x))[0]
bad=[]
for id in range(9900501,9900509):
 old=int(f(f(9973250+id)-9900501));new=int(f(9973250+f(id-9900501)))
 assert new==9973250+(id-9900501)
 if old!=new:bad.append([id,old,new])
assert bad
(W/'float32-routing.json').write_text(json.dumps({'old_failures':bad,'new_all_eight_exact':True},indent=2),'utf8')
print('HKS76: three branches staged; float32 routing fixed; ground identity restored before exit; native sprint excluded in flight')
