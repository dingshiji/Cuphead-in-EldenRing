from er_data import *
from soulstruct.flver import FLVER
from soulstruct.flver.face_set import FaceSet
from soulstruct.containers import TPF,TPFTexture
from PIL import Image
import numpy as np,copy,subprocess,hashlib
P=PROJECT;W=P/'work/ghost73';O=W/'visual';O.mkdir(exist_ok=True)
names=['cream','white','black','red','yellow','sole','inside','pink','spirit','blue']
colors=[(238,235,220),(250,250,245),(24,27,34),(233,65,72),(230,178,91),(65,46,35),(104,66,47),(255,108,184),(125,207,245),(55,160,238)]
pixels=np.zeros((320,256,4),dtype=np.uint8);pixels[:,:,3]=255
for row,col in enumerate(colors):
 for x in range(256):pixels[row*32:(row+1)*32,x,:3]=np.array(col)*(.65+.35*x/255)
Image.fromarray(pixels).save(O/'ghost-palette.png')
exe='@TOOLS@/sekiro-export/soulstruct-2.6.0/io_soulstruct_lib/soulstruct/src/soulstruct/base/textures/texconv.exe'
subprocess.run([exe,'-nologo','-y','-f','BC7_UNORM','-m','1','-o',str(O),str(O/'ghost-palette.png')],check=True,capture_output=True,creationflags=subprocess.CREATE_NO_WINDOW)
tp=TPF.from_path(P/'work/visual7/s34031_a.tpf');tp.textures=[TPFTexture(stem='s89889_a',format=102,mipmap_count=1,data=(O/'ghost-palette.dds').read_bytes())]
(O/'s89889_a.tpf').write_bytes(bytes(tp));reports=[]
for mid,character in [(89880,'ghost-cuphead'),(89881,'ghost-mugman'),(89882,'ghost-cuphead')]:
 data=json.loads((W/f'models/{character}-mesh.json').read_text('utf8'))
 items=data['meshes']
 if mid==89882:items=[m for m in items if 'heart' in m['name'].lower()]
 f=FLVER.from_path(P/'work/campaign33/s83025.flver');template=copy.deepcopy(f.meshes[0]);f.meshes=[]
 for bone in f.bones:
  bone.rotate=type(bone.rotate)((0,0,0));bone.translate=type(bone.translate)((0,0,0));bone.scale=type(bone.scale)((1,1,1))
 for color in sorted({m['color'] for m in items}):
  positions=[];normals=[];triangles=[]
  for m in items:
   if m['color']!=color:continue
   offset=len(positions);positions+=m['positions'];normals+=m['normals'];triangles += [[i+offset for i in t] for t in m['triangles']]
  p=np.array(positions);p[:,1]-=1.10
  if mid==89882:p[:,2]+=.26
  # Original source faces -Z; FXR meshes use +Z forward.
  p[:,[0,2]]*=-1;n=np.array(normals);n[:,[0,2]]*=-1
  mesh=copy.deepcopy(template);a=np.zeros(len(p),dtype=template.vertex_arrays[0].array.dtype)
  a['position']=p;a['normal']=n;a['normal_w']=0;a['color_0']=1
  light=np.array([-.3,.8,.5]);light/=np.linalg.norm(light);shade=np.clip(.5+.5*n@light,0,1)
  row=names.index('blue' if character.endswith('mugman') and color=='red' else color)
  a['uv_0'][:,0]=(.5+shade*255)/256;a['uv_0'][:,1]=(row*32+16)/320
  mesh.vertex_arrays[0].array=a;mesh.face_sets=[FaceSet(flags=0,is_triangle_strip=False,use_backface_culling=False,unk_x06=0,vertex_indices=np.array(triangles,dtype=np.uint32))]
  mesh.material.name=f'Ghost73_{mid}_{color}';mesh.material.textures[0].path='s89889_a.tif'
  assert 'S[A]_al_GXFlver' in mesh.material.mat_def_path
  f.meshes.append(mesh)
 f.refresh_bounding_boxes();f.refresh_bone_bounding_boxes(in_local_space=True)
 dest=O/f's{mid}.flver';dest.write_bytes(bytes(f));actual=FLVER.from_path(dest)
 pos=np.concatenate([m.vertex_arrays[0].array['position'] for m in actual.meshes]);assert np.isfinite(pos).all() and np.abs(pos).max()<3
 reports.append({'id':mid,'vertices':len(pos),'bounds':[pos.min(0).tolist(),pos.max(0).tolist()],'sha256':hashlib.sha256(dest.read_bytes()).hexdigest()})
(P/'reports/ghost-models73.json').write_text(json.dumps({'models':reports,'game_tested':False,'source':'procedural geometry checked against locally owned original game sprite frames'},indent=2),'utf8')
print('GHOST_MODELS73',reports)
