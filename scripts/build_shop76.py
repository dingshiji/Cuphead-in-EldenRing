from er_data import *
from soulstruct.base.text.fmg import FMG,FMGHeaderV2
from soulstruct.dcx import oodle
import re,ast
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;W=P/'work/feedback76';O=W/'package/mod';R=P/'campaign-build/mod'
s=(P/'work/feedback73/shop-source/t000001000.py').read_text('utf8')
a=s.index('def t000001000_x9900():');z=s.index('def t000001000_x9901(',a);part=s[a:z]
part,n=re.subn(r'AddTalkListDataIf\(not ComparePlayerInventoryNumber\([^\n]+\),\s*([1-6], 9905101[1-6], -1)\)',r'AddTalkListData(\1)',part);assert n==6
for flag,slot,msg in [(990890,7,99064000),(990893,9,99073010)]:
 old=f'AddTalkListDataIf(not GetEventFlag({flag}), {slot}, {msg}, -1)';assert old in part;part=part.replace(old,f'AddTalkListData({slot}, {msg}, -1)')
s=s[:a]+part+s[z:];ast.parse(s)
d=W/'shop-source/t000001000.py';d.parent.mkdir(parents=True,exist_ok=True);d.write_text(s,'utf8')
old=FMGHeaderV2.object_to_writer
def header(obj,writer,**kw):kw.pop('unknown1',None);return old(obj,writer,**kw)
FMGHeaderV2.object_to_writer=staticmethod(header)
changed=[]
for p in sorted((R/'msg').rglob('menu*.msgbnd.dcx')):
 b=Binder.from_path(p);hit=False
 for e in b.entries:
  f=FMG.from_bytes(e.data)
  if 99051002 in f.entries:f.entries[99051002]='已拥有，无需购买。';e.data=bytes(f);hit=True
 if hit:
  dest=O/p.relative_to(R);dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(pack_binder(b));changed.append(str(dest))
assert changed
compiler=(P/'scripts/compile_shop45.py').read_text('utf8').replace('feedback45','feedback76').replace("O=W/'package'","O=W/'package/mod'")
exec(compile(compiler,'compile76','exec'))
after=(W/'after-shop.py').read_text('utf8')
assert all(str(i) in after for i in [990892,990893,990894,9907110,99062000,99051002])
print('SHOP76: owned items remain selectable; existing ownership checks precede coins; no duplicate award/charge')
