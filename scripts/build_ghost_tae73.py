"""Add animation-owned ghost release readiness without touching other timelines."""
from er_data import *
from soulstruct.dcx import oodle
from copy import deepcopy
from repair64_common import append_sp
import repair64_common as common
import shutil, subprocess, xml.etree.ElementTree as ET, hashlib
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
W=PROJECT/'work/ghost73/timeline';W.mkdir(parents=True,exist_ok=True)
O=PROJECT/'work/feedback73/package'
b=Binder.from_path(PROJECT/'campaign-build/mod/chr/c0000.anibnd.dcx')
before={e.name:hashlib.sha256(e.data).hexdigest() for e in b.entries}
entry=next(e for e in b.entries if e.name=='a00.tae')
(W/'a00.tae').write_bytes(entry.data)
shutil.copy2(PROJECT/'work/feedback58/project.json',W/'project.json')
env=dict(os.environ)
for key,rel in [('APPDATA','work/appdata'),('LOCALAPPDATA','work/localappdata'),('TEMP','work/tmp'),('TMP','work/tmp'),('DOTNET_BUNDLE_EXTRACT_BASE_DIR','work/bundle73')]:
    path=PROJECT/rel;path.mkdir(exist_ok=True);env[key]=str(path)
exe='@TOOLS@/WitchyBND-3.0.1.0/WitchyBND.exe'
def witchy(path,label):
    result=subprocess.run([exe,'-s',str(path)],cwd=str(Path(exe).parent),env=env,capture_output=True,creationflags=subprocess.CREATE_NO_WINDOW)
    (W/(label+'.log')).write_bytes(result.stdout+result.stderr)
    assert result.returncode==0,(label,result.stdout[-1000:],result.stderr[-1000:])
witchy(W/'a00.tae','unpack')
folder=W/'a00-tae';saved={p.name:p.read_bytes() for p in folder.glob('anim-*.xml')}
path=folder/'anim-081110.xml'
tree=ET.parse(path if path.exists() else folder/'anim-080080.xml');root=tree.getroot()
root.find('name').text='a000_081110.hkt'
template=ET.parse(folder/'anim-080080.xml').getroot()
root.find('events').clear();root.find('eventGroups').clear()
root.find('header/loopByDefault').text='false'
# The authored EX contains native collision/gravity flags and a readiness marker.
# Retain the safe flags, but do not introduce invulnerability or float flags.
for e in template.find('events'):
    typ=int(e.findtext('type'))
    params={p.get('name'):p.get('value') for p in e.find('params')}
    if not (typ==67 or (typ==0 and params.get('FlagType') in ['27','28','51'])):
        continue
    ev=deepcopy(e);group=deepcopy(template.find('eventGroups')[int(e.findtext('group'))])
    ev.find('group').text=str(len(root.find('eventGroups')))
    root.find('eventGroups').append(group)
    ev.find('startTime').text='0.55' if typ==67 else '0'
    ev.find('endTime').text='1.15' if typ==67 else '1.8'
    if typ==67:
        next(p for p in ev.find('params') if p.get('name')=='SpEffectID').set('value','9973220')
    root.find('events').append(ev)
assert len(root.find('events'))==4
ET.indent(tree);tree.write(path,encoding='utf-8',xml_declaration=True)
def semantic(node):
    return (node.tag,tuple(sorted(node.attrib.items())),(node.text or '').strip(),tuple(semantic(c) for c in node))
expected=semantic(root)
witchy(folder,'pack')
entry.data=(W/'a00.tae').read_bytes()
dest=O/'mod/chr/c0000.anibnd.dcx';dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(pack_binder(b))
check=Binder.from_path(dest)
assert [e.name for e in check.entries if hashlib.sha256(e.data).hexdigest()!=before[e.name]]==['a00.tae']
# Re-extract the serialized TAE and compare all untouched animation XMLs.
assert folder.resolve()==(PROJECT/'work/ghost73/timeline/a00-tae').resolve()
assert folder.resolve().is_relative_to((PROJECT/'work/ghost73').resolve())
shutil.rmtree(folder)
witchy(W/'a00.tae','roundtrip')
assert semantic(ET.parse(path).getroot())==expected
for name,data in saved.items():
    if name!='anim-081110.xml':assert (folder/name).read_bytes()==data,name
reg=read_regulation(O/'mod/regulation.bin');se,sp=read_param(reg,'SpEffectParam')
if 9973220 not in sp.rows:
    marker=deepcopy(sp[9900213]);marker['effectEndurance']=.08;marker['saveCategory']=-1;marker['vfxId']=-1
    se.data=append_sp(se.data,{9973220:bytes(marker)})
    common.O=O;common.write_reg64(reg)
preserved=len(saved)-int('anim-081110.xml' in saved)
dump_json(PROJECT/'reports/ghost-timeline73.json',{'changed_animation':81110,'marker':9973220,'window':[.55,1.15],'untouched_timelines':preserved,'roundtrip':True,'game_tested':False})
print('GHOST_TAE73',preserved,'other timelines unchanged; marker 9973220 at .55–1.15s')
