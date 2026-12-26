from pathlib import Path
P=Path(__file__).resolve().parents[1]
s=(P/'scripts/build_models.py').read_text('utf8')
s=s.replace('from er_data import *','from er_data import *\nfrom flver_skeleton56 import read_skeleton,write_with_skeleton')
s=s.replace("PROJECT/'assets/cuphead-mesh.json'","PROJECT/'work/ghost73/models/mugman-mesh.json'")
s=s.replace("colors=look['palette_linear']","colors=look['palette_linear'].copy();colors['red']=[.035,.39,.78,1]")
s=s.replace("'cuphead_'","'mugman73_'").replace("'cuphead_normal'","'mugman73_normal'").replace("'cuphead_metallic'","'mugman73_metallic'")
s=s.replace('entry.data=bytes(f)','entry.data=write_with_skeleton(f,read_skeleton(entry.data))')
s=s.replace("PROJECT/'work/staging/parts'/f'{name}.partsbnd.dcx'","PROJECT/'work/feedback73/package/mod/parts'/f'{part}_m_9820.partsbnd.dcx'")
s=s.replace("    if part=='bd':\n        (output.parent/'bd_f_1250.partsbnd.dcx').write_bytes(output.read_bytes())","    for gender in ['f','a']:\n        (output.parent/f'{part}_{gender}_9820.partsbnd.dcx').write_bytes(output.read_bytes())")
s=s.replace("PROJECT/'reports/model-build.json'","PROJECT/'reports/mugman-model73.json'")
exec(compile(s,str(P/'scripts/build_models.py'),'exec'))
