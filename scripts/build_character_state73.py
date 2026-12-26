from er_data import *
from repair64_common import append_sp
import repair64_common as common
from copy import deepcopy
from soulstruct.eldenring.events import EMEVD
from campaign_damage28 import HEADER
from soulstruct.dcx import oodle
from lupa.lua51 import LuaRuntime
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;W=P/'work/feedback73';O=W/'package';R=P/'campaign-build'
reg=read_regulation(R/'mod/regulation.bin')
se,sp=read_param(reg,'SpEffectParam');ve,vfx=read_param(reg,'SpEffectVfxParam');pe,pro=read_param(reg,'EquipParamProtector')
new={}
for id in [9973200,9973201,9973202]:
 assert id not in sp.rows
 r=deepcopy(sp[9970002]);r['effectEndurance']=-1;r['saveCategory']=-1;r['vfxId']=-1;new[id]=bytes(r)
assert 9973200 not in pro.rows
r=deepcopy(pro[630000]);r['equipModelId']=9820;pro.rows[9973200]=r;pe.data=pack_param(pro)
for id,source in [(9973210,9973000),(9973211,9973001)]:
 assert id not in sp.rows and id not in vfx.rows
 r=deepcopy(sp[source]);r['vfxId']=id;new[id]=bytes(r)
 r=deepcopy(vfx[source]);r['transformProtectorId']=9973200;vfx.rows[id]=r
se.data=append_sp(se.data,new);ve.data=pack_param(vfx)
common.O=O;common.write_reg64(reg)
ev=EMEVD.from_path(R/'mod/event/common.emevd.dcx');before={i:e.to_numeric() for i,e in ev.events.items()}
assert 99007873 not in ev.events
lines=['    DisableNetworkSync()']
for flag,fx in [(990892,9973200),(990894,9973201),(990893,9973202)]:
 lines += [f'    if FlagEnabled({flag}) and CharacterHasSpecialEffect(PLAYER, 9900000):',f'        AddSpecialEffect(PLAYER, {fx})','    else:',f'        RemoveSpecialEffect(PLAYER, {fx})']
lines+=['    Wait(0.1)','    Restart()']
source=HEADER+'@ContinueOnRest(0)\ndef Constructor():\n    RunEvent(99007873)\n@RestartOnRest(99007873)\ndef CharacterState73():\n'+'\n'.join(lines)+'\n'
generated=EMEVD.from_evs_string(source,map_name='features73')
ev.events[99007873]=generated.events[99007873]
ev.events[0].instructions=deepcopy(generated.events[0].instructions)+ev.events[0].instructions
for i,ins in enumerate(ev.events[0].instructions):
 for rep in ins.event_arg_replacements:rep.instruction_line=i
dest=O/'mod/event/common.emevd.dcx';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(bytes(ev))
check=EMEVD.from_path(dest)
for i,numeric in before.items():
 if i!=0:assert check.events[i].to_numeric()==numeric,i
(W/'character-state.evs.py').write_text(source,'utf8')
for root,out in [(R,O),(P/'boss-presets-current/runtime',W/'boss-package/runtime')]:
 s=(root/'mod/action/script/c0000.hks').read_text('utf8')
 start=s.index('local function CupheadGroundVisual68(');end=s.index('\nlocal CupheadGroundOwned72=',start)
 s=s[:start]+'''local function CupheadGroundVisual68(dt,enabled)
    local ground=enabled and (not Flight.active or CupheadNativeBusy46())
    local mug=CupheadHas(9973200)
    local body=mug and 9973210 or 9973000
    local head=mug and 9973211 or 9973001
    for _,id in ipairs({9973000,9973001,9973210,9973211}) do
        if not ground or (id~=body and id~=head) then CupheadClear(id) end
    end
    if ground then
        for _,id in ipairs({9900501,9900502,9900503,9900504,9900505,9900506,9900507,9900508}) do
            if CupheadHas(id) then CupheadClear(id) end
        end
        if not CupheadHas(body) then CupheadAdd(body) end
        if not CupheadHas(head) then CupheadAdd(head) end
    end
end
'''+s[end:]
 anchor='local function FlightVisual(mini)';s=s.replace(anchor,anchor+'\n    CupheadClear(9973210);CupheadClear(9973211)')
 LuaRuntime().execute('assert(loadstring(...))',s)
 dest=out/'mod/action/script/c0000.hks';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(s,'utf8')
print('CHARACTER_STATE73_STAGED; existing event bodies preserved; ground Mugman only, plane variant pending')
