from er_data import *
from tuning54 import CATEGORIES,marker,flag
from tuning67 import factor,step
from soulstruct.dcx import oodle
from copy import deepcopy
import ctypes as C,struct,ast,types,hashlib,json
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
W=PROJECT/'work/feedback67';O=W/'package'
build=json.loads((PROJECT/'reports/tuning-build54.json').read_text('utf8'))
old=read_regulation(PROJECT/'campaign-build/mod/regulation.bin');new=read_regulation(O/'mod/regulation.bin')
checks=0
def check(x,msg):
 global checks
 assert x,msg
 checks+=1
for e in old.entries:
 if e.name!='SpEffectParam.param':check(e.data==next(n.data for n in new.entries if n.name==e.name),e.name)
before=read_param(old,'SpEffectParam')[1];after=read_param(new,'SpEffectParam')[1]
for id,r in before.rows.items():check(bytes(r)==bytes(after[id]),('preserved row',id))
packed=read_param(new,'FinalDamageRateParam')[0].data
d=C.WinDLL(str(PROJECT/'work/campaign67/native/cuphead-runtime67.dll'))
apply=d.CupheadTestTuning54;apply.argtypes=[C.c_void_p,C.c_uint64,C.POINTER(C.c_uint32)];apply.restype=C.c_int
settings=d.CupheadTestTuningSettings54;settings.argtypes=[C.c_void_p,C.POINTER(C.c_uint32)];settings.restype=C.c_int
buf=C.create_string_buffer(packed);values=(C.c_uint32*18)(*([4]*18))
for cat in range(18):
 for raw in range(1,32):
  C.memmove(buf,packed,len(packed));values[:]=[4]*18;values[cat]=raw
  check(apply(buf,len(packed),values)>=0,'native apply')
  expected=bytearray(packed)
  for row in build['rates']:
   rates=list(row['baseline']);rates[:5]=[C.c_float(v*C.c_float(factor(values[row['category']])).value).value for v in rates[:5]]
   struct.pack_into('<7f',expected,row['data'],*rates)
  check(buf.raw[:len(packed)]==expected,('native exact category',cat,raw))
  values[cat]=4;check(apply(buf,len(packed),values)>=0 and buf.raw[:len(packed)]==packed,'restore')
for offset in [build['rates'][-1]['descriptor'],build['rates'][-1]['descriptor']+8,build['type_offset']]:
 bad=bytearray(packed);bad[offset]^=1;C.memmove(buf,bytes(bad),len(bad));values[:]=[31]*18
 check(apply(buf,len(bad),values)<0 and buf.raw[:len(bad)]==bad,'malformed table untouched')
C.memmove(buf,packed,len(packed));values[:]=[4]*18;values[0]=32
check(apply(buf,len(packed),values)<0 and buf.raw[:len(packed)]==packed,'invalid code rejected')
# Execute the actual DLL marker decoder.
helper=(PROJECT/'scripts/test_tuning54.py').read_text('utf8')
exec(helper[helper.index('def owner(ids):'):helper.index('for cat in range(len(CATEGORIES)):',helper.index('def owner(ids):'))])
for cat in range(18):
 for raw in range(1,32):
  o,e,nodes=owner([9900000]+([] if raw==4 else [marker(cat,raw)]))
  check(settings(o,values)==1,'marker accepted');expected=[4]*18;expected[cat]=raw
  check(list(values)==expected,'marker exact')
# Execute compiled/decompiled grace menu against persisted flag state.
def functions(p):return {n.name:n for n in ast.parse(p.read_text('utf8')).body if isinstance(n,ast.FunctionDef)}
before=functions(W/'before-shop.py');after=functions(W/'after-shop.py')
helper=(PROJECT/'scripts/test_tuning54.py').read_text('utf8')
exec(helper[helper.index('class Strip('):helper.index('for name,f in before.items():')])
for name,f in before.items():
 if name!='t000001000_x9941':check(clean(f,before)==clean(after[name],after),('unchanged grace function',name))
code=compile(ast.Module(body=[after['t000001000_x9941']],type_ignores=[]),'<compiled67 menu>','exec')
for cat in range(18):
 for start in range(32):
  for action in [2,3,4]:
   store={flag(i):4 for i in range(18)};store[flag(cat)]=start;store[990880]=44
   initial=dict(store);state={'selection':action,'lists':0,'entries':[],'saves':0}
   def clear():
    state['lists']+=1;state['entries']=[]
    if state['lists']>1:state['selection']=99
   def save(_):state['saves']+=1
   env={'_':None,'GetEventFlagValue':lambda f,b:store[f],'SetEventFlagValue':lambda f,b,v:store.__setitem__(f,v),'CloseShopMessage':lambda:None,'ClearPreviousMenuSelection':lambda:None,'ClearTalkListData':clear,'AddTalkListData':lambda slot,text,unk:state['entries'].append((slot,text)),'ShowShopMessage':lambda _:None,'RequestSave':save,'TalkOptionsType':types.SimpleNamespace(Regular=0),'CheckSpecificPersonMenuIsOpen':lambda *_:False,'CheckSpecificPersonGenericDialogIsOpen':lambda *_:False,'GetTalkListEntryResult':lambda:state['selection'],'GetCurrentStateElapsedTime':lambda:1,'t000001000_x4':lambda **_:True}
   exec(code,env);env['t000001000_x9941'](flag(cat),99063000+cat*32)
   wanted=step(start,1 if action==2 else -1) if action!=4 else 4
   check(store[flag(cat)]==wanted,('menu',cat,start,action,store[flag(cat)],wanted))
   check(all(store[f]==v for f,v in initial.items() if f!=flag(cat)),'other settings unchanged')
   check((1,99063000+cat*32+wanted) in state['entries'],'display reads saved code')
   check(state['saves']>0 or start==wanted,'changed value requests save')
report={'passed':True,'checks':checks,'native_dll_sha256':hashlib.sha256((PROJECT/'work/campaign67/native/cuphead-runtime67.dll').read_bytes()).hexdigest(),'game_tested':False,'live_save_writes':False}
(PROJECT/'reports/tuning-tests67.json').write_text(json.dumps(report,indent=2),'utf8')
print('TUNING67_OK',checks)
