from er_data import *
from repair64_common import append_sp
import repair64_common as common
from copy import deepcopy
from lupa.lua51 import LuaRuntime
import shutil
W=PROJECT/'work/ghost73';O=PROJECT/'work/feedback73/package'
base=W/'before-mugman-plane-state.bin'
if not base.exists():shutil.copy2(O/'mod/regulation.bin',base)
reg=read_regulation(base);se,sp=read_param(reg,'SpEffectParam');ve,vfx=read_param(reg,'SpEffectVfxParam');pe,protect=read_param(reg,'EquipParamProtector')
new={};rows=[];protector_map={}
for ix,source in enumerate(range(9900501,9900509)):
    effect=9973250+ix;visual=effect
    assert effect not in sp.rows and visual not in vfx.rows
    r=deepcopy(sp[source]);source_visual=r['vfxId'];r['vfxId']=visual;new[effect]=bytes(r)
    v=deepcopy(vfx[source_visual]);old_pro=v['transformProtectorId']
    if old_pro not in protector_map:
        pid=9973260+len(protector_map);assert pid not in protect.rows
        p=deepcopy(protect[old_pro]);old_model=p['equipModelId'];assert 9810<=old_model<=9813
        p['equipModelId']=old_model+20;protect.rows[pid]=p;protector_map[old_pro]=pid
    v['transformProtectorId']=protector_map[old_pro];vfx.rows[visual]=v
    rows.append({'original':source,'mugman':effect,'protector':protector_map[old_pro]})
se.data=append_sp(se.data,new);ve.data=pack_param(vfx);pe.data=pack_param(protect);common.O=O;common.write_reg64(reg)
for label,root in [('campaign',O),('boss',PROJECT/'work/feedback73/boss-package/runtime')]:
    path=root/'mod/action/script/c0000.hks'
    source=W/(label+'-before-plane-state.hks')
    # Caller must regenerate this snapshot if the controller builder is rerun.
    if not source.exists():source.write_bytes(path.read_bytes())
    s=source.read_text('utf8')
    a='local function CupheadHas(id) return env(GetSpEffectID,id)==TRUE end'
    assert s.count(a)==1
    s=s.replace(a,'''local function CupheadPlaneVisualId73(id)
    if id>=9900501 and id<=9900508 and env(GetSpEffectID,9973200)==TRUE then
        return 9973250+id-9900501
    end
    return id
end
local function CupheadHas(id) return env(GetSpEffectID,CupheadPlaneVisualId73(id))==TRUE end''')
    a='local function CupheadClear(id) act(ClearSpEffect,id) end';assert s.count(a)==1
    s=s.replace(a,'''local function CupheadClear(id)
    act(ClearSpEffect,id)
    if id>=9900501 and id<=9900508 then act(ClearSpEffect,9973250+id-9900501) end
end''')
    a='local function CupheadAdd(id) act(AddSpEffect,id) end';assert s.count(a)==1
    s=s.replace(a,'''local function CupheadAdd(id)
    local visual=CupheadPlaneVisualId73(id)
    if id>=9900501 and id<=9900508 then
        act(ClearSpEffect,visual==id and 9973250+id-9900501 or id)
    end
    act(AddSpEffect,visual)
end''')
    start=s.index('local function CupheadGroundVisual68(')
    end=s.index('\nlocal CupheadGroundOwned72=',start)
    visual=s[start:end]
    assert visual.count('if CupheadHas(id) then CupheadClear(id) end')==1
    visual=visual.replace('if CupheadHas(id) then CupheadClear(id) end','CupheadClear(id) -- clears both character variants on return to human')
    s=s[:start]+visual+s[end:]
    LuaRuntime().execute('assert(loadstring(...))',s);path.write_text(s,'utf8')
(PROJECT/'reports/mugman-plane-state73.json').write_text(json.dumps({'rows':rows,'game_tested':False,'installed':False},indent=2),'utf8')
print('MUGMAN_PLANE_STATE73',len(rows),'visual effects; ordinary/mini/super forms routed')
