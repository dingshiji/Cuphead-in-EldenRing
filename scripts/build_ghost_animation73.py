"""Stage a chest-up ghost summon on native Gesture_111_OneShot.

Only authoring helpers from the old animation builder are loaded; its build loop
is deliberately excluded. Installed animation bundles are never written.
"""
from pathlib import Path
import hashlib
helper=Path(__file__).with_name('build_animations.py').read_text('utf8')
assert helper.count('clips={};report=[]')==1
exec(compile(helper.split('clips={};report=[]')[0],str(Path(__file__).with_name('build_animations.py')),'exec'))
out=PROJECT/'work/ghost73/animation';out.mkdir(parents=True,exist_ok=True)
hi=Binder.from_path(PROJECT/'campaign-build/mod/chr/c0000_a00_hi.anibnd.dcx')
before={e.name:hashlib.sha256(e.data).hexdigest() for e in hi.entries}
native=AnimationHKX.from_binder(hi,'a000_080000.hkx');use_native_metadata(native)
native_raw=next(e.data for e in hi.entries if e.name=='a000_080000.hkx')
assert not any(e.name=='a000_081110.hkx' or e.entry_id==1000081110 for e in hi.entries)
new_entry=deepcopy(next(e for e in hi.entries if e.name=='a000_080000.hkx'))
new_entry.path=new_entry.path.replace(new_entry.name,'a000_081110.hkx')
new_entry.entry_id=1000081110;hi.entries.append(new_entry)
hi.entries.sort(key=lambda e:e.entry_id)
pose=deepcopy(base)
# Front is -Z. Positive X tilts the cup opening back toward the sky.
rotate_world(pose,'Spine',18)
rotate_world(pose,'Head',25)
for side,sign in [('R',-1),('L',1)]:
    shoulder=np.array(world(pose)[indices[side+'_UpperArm']].translation)
    arm(pose,side,shoulder+np.array((sign*.26,-.33,.17)))
duration=1.8;frames=[];roots=[]
for frame in range(round(duration*30)+1):
    t=frame/30
    amount=min(1,t/.30,max(0,(duration-t)/.35))
    amount=amount*amount*(3-2*amount)
    frames.append(blend_pose(base,pose,amount))
    roots.append([0.,0.,0.,0.])
old=HKX2010.from_minimal_data_interleaved(frames,list(range(len(bones))),np.array(roots,dtype=np.float32),track_names=names)
old.hk_format=HavokFileFormat.Packfile
old.packfile_header_info=PackfileHeaderInfo(header_version=PackFileVersion.Version0x08,pointer_size=4,is_little_endian=True,reuse_padding_optimization=0,contents_version_string='hk_2010.2.0-r1',flags=0,header_extension=None)
source=out/'81110-interleaved.hkx';target=out/'81110-spline.hkx';source.write_bytes(bytes(old))
subprocess.run(['@TOOLS@/sekiro-export/soulstruct-2.6.0/io_soulstruct_lib/soulstruct-havok/src/soulstruct/havok/resources/CompressAnim.exe',str(source),str(target),'1','0.001'],check=True,creationflags=subprocess.CREATE_NO_WINDOW,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
a=AnimationHKX.from_2010_hkx(HKX2010.from_path(target));container=a.animation_container.hkx_container
container.animations[0].type=3;container.bindings[0].animation=container.animations[0]
a.hsh_overrides=native.hsh_overrides.copy();a.root.namedVariants[0].name=native.root.namedVariants[0].name
container.bindings[0].originalSkeletonName=native.animation_container.hkx_binding.originalSkeletonName
raw=build_native_animation(native_raw,native,a)
next(e for e in hi.entries if e.name=='a000_081110.hkx').data=raw
dest=PROJECT/'work/feedback73/package/mod/chr/c0000_a00_hi.anibnd.dcx';dest.parent.mkdir(parents=True,exist_ok=True)
dest.write_bytes(pack_binder(hi));check=Binder.from_path(dest)
changed=[e.name for e in check.entries if e.name not in before or hashlib.sha256(e.data).hexdigest()!=before[e.name]]
assert changed==['a000_081110.hkx'],changed
clip=AnimationHKX.from_binder(check,changed[0]);c=clip.animation_container
assert c.hkx_animation.numberOfTransformTracks==150
assert np.allclose(c.hkx_animation.extractedMotion.referenceFrameSamples,0)
assert abs(c.hkx_animation.duration-duration)<1e-4
c.load_data();samples=c.spline_data.to_interleaved_transforms(c.hkx_animation.numFrames,c.hkx_animation.maxFramesPerBlock)
assert len(samples)==55
for frame in samples:
    for transform in frame:
        assert np.isfinite(np.array(transform.translation)).all()
        assert np.isfinite(transform.rotation.rotation.as_quat()).all()
w=world(frames[25])
dump_json(out/'cast-pose.json',{'world':{n:{'position':list(v.translation),'quaternion':list(v.rotation)} for n,v in zip(names,w)}})
dump_json(PROJECT/'reports/ghost-animation73.json',{'changed':changed,'duration':duration,'frames':len(samples),'root_motion':'zero','node':'Gesture_111_OneShot','sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'game_tested':False,'pending':['controller integration','in-game playback']})
print('GHOST_ANIMATION73',changed,'55 frames, native payload roundtrip, all other clips unchanged')
