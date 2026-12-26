from build77 import *
rel='mod/action/script/c0000.hks'
h=(P/'balance75-build'/rel).read_bytes()
assert h.count(b'balance75r76:')==1
dst=W/'balance-package'/rel
dst.parent.mkdir(parents=True,exist_ok=True)
dst.write_bytes(h.replace(b'balance75r76:',b'balance75r77:'))
old=FMGHeaderV2.object_to_writer
def header(obj,writer,**kw):
 kw.pop('unknown1',None)
 return old(obj,writer,**kw)
FMGHeaderV2.object_to_writer=staticmethod(header)
curve=json.loads((P/'balance75-build/manifest.json').read_text('utf8'))['balance75']['curve']
for p in (O/'mod/msg').glob('*/menu*.dcx'):
 b=Binder.from_path(p)
 for e in b.entries:
  if e.name!='EventTextForTalk.fmg':continue
  f=FMG.from_bytes(e.data)
  for i,x in enumerate(curve):
   k=99058100+i
   assert k in f.entries
   v=x['new']
   f.entries[k]=f'Active level {i}  ×{v:.2f}' if p.parent.name=='engus' else f'实际生效等级：{i}（伤害 ×{v:.2f}）'
  e.data=bytes(f)
 dst=W/'balance-package'/p.relative_to(O)
 dst.parent.mkdir(exist_ok=True,parents=True)
 dst.write_bytes(pack_binder(b))
 e=next(e for e in Binder.from_path(dst).entries if e.name=='EventTextForTalk.fmg')
 assert FMG.from_bytes(e.data).entries==f.entries

