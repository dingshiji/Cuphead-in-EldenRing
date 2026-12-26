"""Stage a horse-only wet-appearance initialization control. No live writes."""
from er_data import *
from repair64_common import append_sp
import repair64_common as common
from copy import deepcopy
import hashlib
P=PROJECT;W=P/'work/horse71';O=W/'package';O.mkdir(exist_ok=True)
reg=read_regulation(P/'campaign-build/mod/regulation.bin')
baseline={e.name:e.data for e in reg.entries}
se,sp=read_param(reg,'SpEffectParam');ve,vfx=read_param(reg,'SpEffectVfxParam');ne,npc=read_param(reg,'NpcParam')
effect_id=9973100
assert effect_id not in sp.rows and effect_id not in vfx.rows
# Use the existing neutral visual effect, NOT a wet gameplay SpEffect.
effect=deepcopy(sp[9973000])
effect['vfxId']=effect_id
effect['effectEndurance']=-1
effect['saveCategory']=-1
visual=deepcopy(vfx[100000])
# This native appearance row selects water's WetAspectParam 1. Verify it
# contains no particles, transformation, camouflage or material animation.
assert visual['wetAspectType']==1
for k in ['midstSfxId','initSfxId','finishSfxId','midstSeId','initSeId','finishSeId','transformProtectorId','materialParamId']:
 assert visual[k]==-1,(k,visual[k])
assert visual['useCamouflage:1']==0 and visual['phantomParamOverwriteType']==0
vfx.rows[effect_id]=visual
se.data=append_sp(se.data,{effect_id:bytes(effect)})
ve.data=pack_param(vfx)
# Both base steed and model-specific steed row, without editing any global
# wetness/material row or any resistances/HP/movement values.
targets=[80000000,80020000]
original={}
for rid in targets:
 r=npc[rid];original[rid]=r.to_dict(use_internal_names=True,ignore_defaults=False)
 assert r['spEffectID18']==-1
 r['spEffectID18']=effect_id
ne.data=pack_param(npc)
common.O=O;common.write_reg64(reg)
check=read_regulation(O/'mod/regulation.bin')
checks=0
for e in check.entries:
 if e.name not in ['SpEffectParam.param','SpEffectVfxParam.param','NpcParam.param']:
  assert e.data==baseline[e.name],e.name;checks+=1
old=read_regulation(P/'campaign-build/mod/regulation.bin')
for name in ['SpEffectParam','SpEffectVfxParam','NpcParam']:
 a=read_param(old,name)[1];b=read_param(check,name)[1]
 for rid,row in a.rows.items():
  if name=='NpcParam' and rid in targets:
   before=row.to_dict(use_internal_names=True,ignore_defaults=False)
   after=b[rid].to_dict(use_internal_names=True,ignore_defaults=False)
   assert {k for k in before if before[k]!=after[k]}=={'spEffectID18'}
  else:assert bytes(row)==bytes(b[rid]),(name,rid)
  checks+=1
result={'passed':True,'checks':checks,'installed':False,'game_tested':False,
 'scope':'Horse-only native water appearance selected at spawn; no actual wet gameplay effect',
 'effect':effect_id,'npc_rows':targets,'source_vfx':100000,'wet_aspect':1,
 'limitations':'May retain native wet sheen; candidate does not prove why initial dry appearance loses color.',
 'live_save_writes':False,'base_regulation_sha256':hashlib.sha256((P/'campaign-build/mod/regulation.bin').read_bytes()).hexdigest(),
 'candidate_sha256':hashlib.sha256((O/'mod/regulation.bin').read_bytes()).hexdigest()}
(W/'candidate.json').write_text(json.dumps(result,indent=2),'utf8')
print('HORSE71_CANDIDATE',checks,'checks; NOT installed; requires in-game verification.')
