"""Derive Mugman's plane variants from the verified installed plane/skeletons."""
from flver_skeleton56 import *
from soulstruct.containers import TPF
from soulstruct.flver.face_set import FaceSet
from soulstruct.dcx import oodle
from PIL import Image
from copy import deepcopy
import numpy as np,subprocess,hashlib,io
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;W=P/'work/ghost73/mugman-plane';W.mkdir(parents=True,exist_ok=True)
O=P/'work/feedback73/package/mod/parts';O.mkdir(parents=True,exist_ok=True)
head=json.loads((P/'work/ghost73/models/mugman-mesh.json').read_text('utf8'))
groups={}
for m in head['meshes']:
    if m['part']=='hd':groups.setdefault('pilot_'+m['color'],[]).append(m)
texconv='@TOOLS@/sekiro-export/soulstruct-2.6.0/io_soulstruct_lib/soulstruct/src/soulstruct/base/textures/texconv.exe'
colors={'red':(42,153,230,255),'dark_red':(25,79,141,255),'pilot_red':(53,167,228,255)}
dds={}
for name,color in colors.items():
    png=W/(name+'.png');Image.new('RGBA',(64,64),color).save(png)
    r=subprocess.run([texconv,'-nologo','-y','-f','BC7_UNORM','-m','0','-o',str(W),str(png)],capture_output=True,creationflags=subprocess.CREATE_NO_WINDOW)
    assert r.returncode==0,r.stdout
    dds[name]=png.with_suffix('.dds').read_bytes();assert struct.unpack_from('<I',dds[name],28)[0]==7
reports=[]
for old in range(9810,9814):
    model=old+20
    for part in ['hd','bd','am','lg']:
        b=Binder.from_path(P/f'campaign-build/mod/parts/{part}_m_{old}.partsbnd.dcx')
        fe=next(e for e in b.entries if e.name.endswith('.flver'));sk=read_skeleton(fe.data);f=FLVER.from_bytes(fe.data)
        renamed={};before_geom={m.material.name:m.vertices['position'].copy() for m in f.meshes}
        for e in b.entries:
            if not e.name.endswith('.tpf'):continue
            tpf=TPF.from_bytes(e.data)
            for t in tpf.textures:
                previous=t.stem;t.stem='mugplane73_'+previous;renamed[previous]=t.stem
                # Longest suffix first so pilot/dark shades remain distinct.
                key=next((k for k in ['pilot_red','dark_red','red'] if previous.endswith('_'+k)),None)
                if key:t.data=dds[key];t.mipmap_count=7;t.format=105
            e.data=bytes(tpf)
        replaced=[]
        for mesh in f.meshes:
            color=mesh.material.name.removeprefix('CupPlane53_')
            if part=='bd' and old==9810 and color in groups:
                positions=[];normals=[];triangles=[]
                for item in groups[color]:
                    offset=len(positions)
                    positions.extend([(p[0]*.85,1.62+(p[1]-1.74)*.85,(p[2]-.02)*.85+.05) for p in item['positions']])
                    normals.extend(item['normals']);triangles.extend([[i+offset for i in t] for t in item['triangles']])
                oldv=mesh.vertices;v=np.zeros(len(positions),dtype=oldv.dtype)
                v['position']=positions;v['normal']=normals;v['color_0']=1;v['uv_0']=.5;v['uv_1']=.5
                v['bone_indices'][:]=oldv['bone_indices'][0];v['bone_weights'][:]=oldv['bone_weights'][0]
                ns=np.asarray(normals);axis=np.tile((0.,1.,0.),(len(ns),1));axis[np.abs(ns[:,1])>.95]=(1,0,0)
                tan=np.cross(axis,ns);tan/=np.maximum(np.linalg.norm(tan,axis=1)[:,None],1e-6)
                v['tangent_0'][:,:3]=tan;v['tangent_0'][:,3]=-1
                mesh.vertex_arrays[0].array=v
                mesh.face_sets=[FaceSet(flags=0,is_triangle_strip=False,use_backface_culling=False,unk_x06=0,vertex_indices=np.asarray(triangles,dtype=np.uint32))]
                replaced.append(color)
            for t in mesh.material.textures:
                if t.path:t.path=renamed[Path(t.path).stem]+'.tif'
        f.refresh_bounding_boxes()
        # Keep the installed skin palette and native skeleton metadata unchanged.
        used=[i for i,bone in enumerate(f.bones) if bone.usage_flags&8]
        assert used==list(range(len(used)))
        for m in f.meshes:
            ids=m.vertices['bone_indices'][m.vertices['bone_weights']>0]
            assert not len(ids) or ids.max()<len(used)
            assert np.isfinite(m.vertices['position']).all() and np.max(np.abs(m.vertices['position']))<5
            if m.material.name.removeprefix('CupPlane53_') not in replaced:
                assert np.array_equal(m.vertices['position'],before_geom[m.material.name])
        fe.data=write_with_skeleton(f,sk)
        for e in b.entries:e.path=e.path.replace(str(old),str(model))
        raw=pack_binder(b)
        for gender in ['m','f','a']:
            dest=O/f'{part}_{gender}_{model}.partsbnd.dcx';dest.write_bytes(raw)
        check=Binder.from_path(O/f'{part}_m_{model}.partsbnd.dcx');cf=next(e.data for e in check.entries if e.name.endswith('.flver'))
        assert read_skeleton(cf)==sk
        reports.append({'model':model,'part':part,'head_groups':replaced,'sha256':hashlib.sha256(raw).hexdigest()})
    print('MUGMAN_PLANE73',old,'->',model,flush=True)
(P/'reports/mugman-plane73.json').write_text(json.dumps({'models':reports,'game_tested':False,'installed':False,'source':'installed plane models and native skeletons'},indent=2),'utf8')
