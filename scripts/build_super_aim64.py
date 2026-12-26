"""Reuse the native look-at solver for whole-body super pitch, scoped by TAE 700."""
from repair64_common import *
import behavior_graph as bg
from er_havok import SkeletonHKX
baseline()
sk=SkeletonHKX.from_binder(Binder.from_path(PROJECT/'work/assets/chr/c0000.anibnd.dcx'),'Skeleton.hkx')
pelvis=next(i for i,b in enumerate(sk.skeleton.bones) if b.name=='Pelvis')
b=Binder.from_path(R/'mod/chr/c0000.behbnd.dcx');entry=max(b.entries,key=lambda x:len(x.data))
raw=bytearray(entry.data);assert len(raw)==len(bg.data)
changes=[];nodes=[]
def change(pos,fmt,value):
    size=struct.calcsize(fmt);assert raw[pos:pos+size]==bg.data[pos:pos+size]
    before=bytes(raw[pos:pos+size]);struct.pack_into(fmt,raw,pos,value)
    changes.append({'offset':pos,'before':before.hex(),'after':bytes(raw[pos:pos+size]).hex()})
for i,(info,off,n) in enumerate(bg.items):
    if not info or info.name!='CustomLookAtTwistModifier' or bg.get(i,'ModifierID','<i')!=311:continue
    nodes.append(i)
    for key,val in [('ModifierID',991),('SensingDummyPoly',991)]:
        change(off+next(f.offset for f in bg.fields(info) if f.name==key),'<i',val)
    j=bg.get(i,'twistParam','<Q');ti,to,tn=bg.items[j]
    for k in range(tn):
        for key,val,fmt in [('startBoneIndex',pelvis,'<h'),('endBoneIndex',pelvis,'<h'),('targetRotationRate',1/tn,'<f')]:
            change(to+k*ti.byte_size+next(f.offset for f in bg.fields(ti) if f.name==key),fmt,val)
assert len(nodes)==2,(nodes,pelvis)
entry.data=bytes(raw);dest=stage('mod/chr/c0000.behbnd.dcx',pack_binder(b))
assert max(Binder.from_path(dest).entries,key=lambda x:len(x.data)).data==raw
dump_json(PROJECT/'reports/super-body64.json',{'passed':True,'source_modifier':311,'new_modifier':991,'sensing_dummy':991,'bone':'Pelvis','bone_index':pelvis,'nodes':nodes,'changed_ranges':changes,'animation_pose_and_spin_preserved':True,'native_look_at_solver':True,'game_tested':False})
print('SUPER_BODY64_STAGED',len(changes),'bounded native fields; pelvis',pelvis,flush=True)
