"""Close Mugman's ceramic underside while preserving verified materials/skin palette."""
from flver_skeleton56 import *
from soulstruct.flver.face_set import FaceSet
from soulstruct.dcx import oodle
import numpy as np
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
O=PROJECT/'work/feedback76/package/mod/parts';O.mkdir(parents=True,exist_ok=True)
report=[]
for part,model,material in [('hd',9820,'Cuphead_white'),('bd',9830,'CupPlane53_pilot_white')]:
 for gender in ['m','f','a']:
  name=f'{part}_{gender}_{model}.partsbnd.dcx';b=Binder.from_path(PROJECT/'campaign-build/mod/parts'/name)
  original={e.name:e.data for e in b.entries};fe=next(e for e in b.entries if e.name.endswith('.flver'));sk=read_skeleton(fe.data);f=FLVER.from_bytes(fe.data)
  m=next(m for m in f.meshes if m.material.name==material);v=m.vertices
  bottom=float(v['position'][:,1].min());indices=np.flatnonzero(np.abs(v['position'][:,1]-bottom)<1e-5)
  ring=np.unique(v['position'][indices],axis=0);assert len(ring)==64,(name,len(ring))
  center=ring.mean(axis=0);order=np.argsort(np.arctan2(ring[:,2]-center[2],ring[:,0]-center[0]));ring=ring[order]
  assert np.max(np.abs(np.linalg.norm(ring[:,[0,2]]-center[[0,2]],axis=1)-(.18 if model==9820 else .153)))<1e-5
  cap=np.repeat(v[indices[:1]],65,axis=0);cap['position']=np.vstack([center,ring]);cap['normal']=(0,-1,0)
  cap['tangent_0']=(1,0,0,-1);cap['uv_0']=.5;cap['uv_1']=.5
  n=len(v);m.vertex_arrays[0].array=np.concatenate([v,cap])
  tris=np.array([[n,n+1+i,n+1+(i+1)%64] for i in range(64)],dtype=np.uint32)
  cross=np.cross(ring[0]-center,ring[1]-center);assert cross[1]<0
  m.face_sets.append(FaceSet(flags=0,is_triangle_strip=False,use_backface_culling=False,unk_x06=0,vertex_indices=tris))
  fe.data=write_with_skeleton(f,sk);(O/name).write_bytes(pack_binder(b))
  back=Binder.from_path(O/name);raw=next(e.data for e in back.entries if e.name.endswith('.flver'));assert read_skeleton(raw)==sk
  cf=FLVER.from_bytes(raw);cm=next(x for x in cf.meshes if x.material.name==material)
  assert len(cm.vertices)==n+65 and np.allclose(cm.vertices['position'][-65:],cap['position'])
  for e in back.entries:
   if e.name!=fe.name:assert e.data==original[e.name]
  for old,new in zip(f.meshes,cf.meshes):assert len(old.vertices)==len(new.vertices)
  report.append({'file':name,'ring_vertices':64,'cap_triangles':64,'bottom_y':bottom})
dump_json(PROJECT/'reports/models76.json',{'passed':True,'closed_bottoms':report,'materials_and_skeleton_preserved':True,'game_tested':False})
print('MODELS76: six model bundles, watertight underside rim, existing BC7 textures/skeleton retained')
