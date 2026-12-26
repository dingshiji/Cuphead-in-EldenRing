from pathlib import Path
import subprocess
P=Path(__file__).resolve().parents[1]; W=P/'work/feedback45'; O=W/'package'
exe='@TOOLS@/esdtool-v0.5/esdtool.exe';rel='script/talk/m00_00_00_00.talkesdbnd.dcx'
out=O/rel;out.parent.mkdir(parents=True,exist_ok=True)
commands=[
 ('before',['-er','-basedir',str(P/'campaign-build/mod'),'-esddir','script/talk','-noannotate','-f','t000001000','-writepy',str(W/'before-shop.py')]),
 ('compile',['-er','-basedir',str(P/'campaign-build/mod'),'-esddir','script/talk','-noannotate','-i',str(W/'shop-source/t000001000.py'),'-writebndfile',str(out)]),
 ('after',['-er','-basedir',str(O),'-esddir','script/talk','-noannotate','-f','t000001000','-writepy',str(W/'after-shop.py')]),
]
for name,args in commands:
 r=subprocess.run([exe,*args],cwd='@TOOLS@/esdtool-v0.5',stdout=subprocess.PIPE,stderr=subprocess.STDOUT,creationflags=subprocess.CREATE_NO_WINDOW)
 (W/f'esd-{name}.log').write_bytes(r.stdout)
 assert r.returncode==0,(name,r.returncode,r.stdout.decode('utf8','replace')[-2000:])
 print(name,r.stdout.decode('utf8','replace')[-1200:],flush=True)
assert out.exists() and (W/'before-shop.py').exists() and (W/'after-shop.py').exists()
print('SHOP45_COMPILED_AND_DECOMPILED')
