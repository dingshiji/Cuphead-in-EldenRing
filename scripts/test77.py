from build77 import *
import itertools,collections,types
s=(W/'after-shop.py').read_text('utf8')
T=types.SimpleNamespace
n=0
for j,own,money,yes,again,history in itertools.product(range(8),*[range(2)]*5):
 fun=[9980,9981,9982,9983,9984,9985,9964,9974][j]
 src=s.split('def t000001000_x'+str(fun)+'():')[1].split('\ndef ')[0]
 flags={990780+j:history,990890:own,990893:own}
 prompts=[];awards=[];cost=[];saved=[]
 def ask(**k):
  prompts.extend(k.values())
  return T(Get=lambda:0 if (yes if len(prompts)==1 else again) else 1,Done=lambda:True)
 env=dict(ItemType=T(Goods=3,Weapon=0),CompareType=T(GreaterOrEqual=1),FlagState=T(On=1,Off=0),
  ComparePlayerInventoryNumber=lambda t,i,c,count,storage:money if i==1516492 else own,
  GetEventFlag=lambda i:flags.get(i,0),SetEventFlag=flags.__setitem__,RequestSave=saved.append,
  AwardItemLot=awards.append,PlayerEquipmentQuantityChange=lambda t,i,v:cost.append(v),
  t000001000_x0=ask,t000001000_x4=lambda **k:True)
 exec('def run():'+src,env)
 env['run']()
 dup=j<5 and (own or history)
 paid=money and yes and (not dup or again) and (j<5 or not own)
 assert cost==([-1] if paid else []),(j,own,money,yes,again,history,cost)
 assert awards==([99051110+j*10] if paid and j<6 else [])
 assert (99051002 in prompts)==bool(dup and money and yes)
 if j>=6 and own:assert prompts==[99077002] and len(saved)==yes
 n+=1
for root,out in branches:
 ev=EMEVD.from_path(P/root/'mod/event/common.emevd.dcx').to_numeric()
 for flag in range(990780,990785):assert not re.search(r'\b'+str(flag)+r'\b',ev),flag
for p in (O/'mod/msg').glob('*/item*.dcx'):
 found={}
 for e in Binder.from_path(p).entries:
  d=FMG.from_bytes(e.data).entries
  if NOTE in d:found[e.name]=d[NOTE]
 assert len(found)==3 and '原版武器' in found['GoodsCaption.fmg'] if p.parent.name!='engus' else 'untested' in found['GoodsCaption.fmg']
r=[l.split('\t') for l in (P/'reports/boss-combat75.tsv').read_text().splitlines()]
assert all(len(x)==17 for x in r)
a={'rows':len(r),'sessions':len({x[0] for x in r}),'events':collections.Counter(x[2] for x in r),'manual':collections.Counter(x[10] for x in r),'victory_F9':collections.Counter(x[13] for x in r if x[2]=='victory_settings'),'settings':collections.Counter(x[11] for x in r if x[2]=='settings'),'last':r[-1]}
dump_json(P/'reports/balance-audit77.json',a)
print(a)
dump_json(P/'reports/tests77.json',{'passed':True,'shop_cases':n,'game_tested':False})

