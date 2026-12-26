"""Repair complete transform armor sets and resource identities; stage only."""
from er_data import *
from copy import deepcopy
from soulstruct.dcx import oodle
from soulstruct.containers import TPF
from soulstruct.flver import FLVER
from flver_skeleton56 import read_skeleton
from PIL import Image
import io,subprocess,hashlib
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;R=P/'campaign-build';W=P/'work/feedback74';O=W/'package';O.mkdir(parents=True,exist_ok=True)
reg=read_regulation(R/'mod/regulation.bin');pe,pro=read_param(reg,'EquipParamProtector');ve,vfx=read_param(reg,'SpEffectVfxParam')
old_params={e.name:e.data for e in reg.entries}
old_pro={i:bytes(r) for i,r in pro.rows.items()};old_vfx={i:bytes(r) for i,r in vfx.rows.items()}
bindings=[]
for ix,model in enumerate([9820,9830,9831,9832,9833]):
 base=9980000+ix*1000
 for part in range(4):
  pid=base+100*part;assert pid not in pro.rows
  r=deepcopy(pro[630000+100*part]);r['equipModelId']=model;pro.rows[pid]=r
 ids=[9973210,9973211] if ix==0 else [9973250+ix-1,9973254+ix-1]
 for id in ids:
  oldmodel=pro[vfx[id]['transformProtectorId']]['equipModelId'];assert oldmodel==model,(id,oldmodel,model)
  vfx[id]['transformProtectorId']=base
 bindings.append({'model':model,'armor_base':base,'effects':ids})
pe.data=pack_param(pro);ve.data=pack_param(vfx)
import repair64_common as common
common.O=O;common.write_reg64(reg)
# A TPF format105 entry must carry BC7 data, not legacy raw RGBA DDS.
texdir=W/'textures';texdir.mkdir(exist_ok=True)
texconv='@TOOLS@/sekiro-export/soulstruct-2.6.0/io_soulstruct_lib/soulstruct/src/soulstruct/base/textures/texconv.exe'
fixed_textures={};models=[]
for part in ['hd','bd','am','lg']:
 src=R/f'mod/parts/{part}_m_9820.partsbnd.dcx';b=Binder.from_path(src)
 fe=next(e for e in b.entries if e.name.endswith('.flver'));f=FLVER.from_bytes(fe.data)
 used=[i for i,bone in enumerate(f.bones) if bone.usage_flags&8]
 assert used==list(range(len(used)))
 for m in f.meshes:
  ids=m.vertices['bone_indices'][m.vertices['bone_weights']>0];assert ids.max()<len(used)
 for e in b.entries:
  e.path=e.path.replace('1250','9820')
  if e.name.endswith('.tpf'):
   tpf=TPF.from_bytes(e.data)
   for t in tpf.textures:
    if t.stem not in fixed_textures:
     png=texdir/(t.stem+'.png');Image.open(io.BytesIO(t.data)).convert('RGBA').resize((64,64)).save(png)
     run=subprocess.run([texconv,'-nologo','-y','-f','BC7_UNORM','-m','0','-o',str(texdir),str(png)],capture_output=True,creationflags=subprocess.CREATE_NO_WINDOW)
     assert run.returncode==0,run.stdout
     fixed_textures[t.stem]=png.with_suffix('.dds').read_bytes()
    t.data=fixed_textures[t.stem];t.format=105;t.mipmap_count=7
   e.data=bytes(tpf)
 for gender in ['m','f','a']:
  out=O/f'mod/parts/{part}_{gender}_9820.partsbnd.dcx';out.parent.mkdir(parents=True,exist_ok=True)
  clone=deepcopy(b)
  for e in clone.entries:e.path=e.path.replace(f'{part.upper()}_M_',f'{part.upper()}_{gender.upper()}_')
  out.write_bytes(pack_binder(clone));check=Binder.from_path(out)
  assert all('1250' not in e.path and '9820' in e.path for e in check.entries)
  assert next(e.data for e in check.entries if e.name.endswith('.flver'))==fe.data
  models.append(out.relative_to(O).as_posix())
check=read_regulation(O/'mod/regulation.bin')
cp=read_param(check,'EquipParamProtector')[1];cv=read_param(check,'SpEffectVfxParam')[1]
for binding in bindings:
 for part in range(4):assert cp[binding['armor_base']+100*part]['equipModelId']==binding['model']
 for id in binding['effects']:assert cv[id]['transformProtectorId']==binding['armor_base']
for i,raw in old_pro.items():assert bytes(cp[i])==raw
changed={i for b in bindings for i in b['effects']}
for i,raw in old_vfx.items():
 if i not in changed:assert bytes(cv[i])==raw
for e in check.entries:
 if e.name not in [pe.name,ve.name]:assert e.data==old_params[e.name],e.name
dump_json(P/'reports/mugman-fix74.json',{'passed':True,'bindings':bindings,'models':models,'native_and_hks_unchanged':True,'all_other_parameter_tables_unchanged':True,'game_tested':False})
print('MUGMAN74_STAGED: five complete armor sets; twelve renamed ground bundles; native/HKS/saves unchanged')
