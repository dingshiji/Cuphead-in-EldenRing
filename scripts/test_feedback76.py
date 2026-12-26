from pathlib import Path
from lupa.lua51 import LuaRuntime
import json,ast,types,hashlib
P=Path(__file__).resolve().parents[1];W=P/'work/feedback76'
source=(W/'package/mod/action/script/c0000.hks').read_text('utf8')
# All existing native weapon, card, aircraft, jump and interaction regressions.
s=(P/'scripts/test_actions73.py').read_text('utf8').replace('feedback73','feedback76').replace('action-tests73','action-tests76').replace("s=s.replace('feedback72','feedback76')","s=s.replace('feedback72','feedback76')")
exec(compile(s,'regression76','exec'),{'__file__':__file__})
counts={}
# Actual visual adapter plus single precision operand-order checks.
a=source.index('local function CupheadPlaneVisualId73(');b=source.index('\nlocal CupheadAction=',a)
lua=LuaRuntime();lua.execute('TRUE=1;GetSpEffectID=1;ClearSpEffect=2;AddSpEffect=3;effects={};env=function(_,id)return effects[id] and 1 or 0 end;act=function(op,id)effects[id]=op==3 and true or nil end')
lua.execute(source[a:b]+'\nHas=CupheadHas;Add=CupheadAdd;Clear=CupheadClear')
counts['visual']=lua.execute('''local n=0
for _,mug in ipairs({false,true}) do
 for id=9900501,9900508 do
  effects[9973200]=mug;Add(id)
  local correct=mug and 9973250+(id-9900501) or id
  assert(effects[correct] and Has(id));n=n+1
  Clear(id);assert(not effects[id] and not effects[9973250+(id-9900501)]);n=n+1
 end
end
return n''')
counts['float32']=len(json.loads((W/'float32-routing.json').read_text())['old_failures'])
# Exercise the real aircraft leave callback, not a separate character switch.
a=source.index('    leave=function(reason)',source.index('local Flight= CupheadFlightController.new'))
b=source.index('    energy=function()',a)
callback=source[a:b].strip().removesuffix(',').replace('leave=function(reason)','Leave=function(reason)',1)
lua.execute('''CupheadHas=Has;CupheadAdd=Add;CupheadClear=Clear
function CupheadCancel()end;function CupheadNativeBusy46()return true end
function CupheadTrace()end;SetMovementScaleMult=4;events={}
local old=act;act=function(op,id)table.insert(events,{op,id});if op==2 or op==3 then old(op,id)end end''')
lua.execute(callback)
counts['exit_identity']=lua.execute('''local n=0
for _,mug in ipairs({false,true})do
 effects={};events={};effects[9973200]=mug
 for id=9900501,9900508 do effects[id]=true;effects[9973250+(id-9900501)]=true end
 Leave('item exit')
 local body=mug and 9973210 or 9973000;local head=mug and 9973211 or 9973001
 assert(effects[body] and effects[head]);n=n+1
 local added,cleared=99999,99999
 for i,e in ipairs(events)do
  if e[1]==3 and e[2]==head then added=i end
  if e[1]==2 and e[2]==9900501 then cleared=i end
 end
 assert(added<cleared);n=n+1
 for id=9900501,9900508 do assert(not effects[id] and not effects[9973250+(id-9900501)]);n=n+1 end
end
return n''')
# Native sprint and idle transitions cannot cancel target facing while flying.
a=source.index('-- Flight owns locomotion');b=source.index('local OriginalJump=ExecJump',a)
lua=LuaRuntime();lua.execute('''Flight={active=false};busy=false;calls=0;variables={}
function CupheadNativeBusy46()return busy end
function SetVariable(k,v)variables[k]=v end
function SpeedUpdate()calls=calls+1 end
for _,k in ipairs({'Idle_onUpdate','Move_onUpdate','MoveNoSync_onUpdate','Move_Upper_onUpdate'})do _G[k]=function()calls=calls+1 end end''')
lua.execute(source[a:b])
counts['locomotion']=lua.execute('''local n=0
for _,active in ipairs({false,true})do for _,blocked in ipairs({false,true})do
 Flight.active=active;busy=blocked;calls=0
 for _,name in ipairs({'SpeedUpdate','Idle_onUpdate','Move_onUpdate','MoveNoSync_onUpdate','Move_Upper_onUpdate'})do _G[name]()end
 assert(calls==((active and not blocked) and 0 or 5));n=n+1
end end
Flight.active=true;busy=false
for frame=1,300 do SpeedUpdate();Idle_onUpdate();Move_onUpdate();assert(variables.MoveSpeedIndex==0 and variables.ToggleDash==0);n=n+1 end
return n''')
# Ownership, including goods in storage, wins over insufficient coin checks.
tree=ast.parse((W/'shop-source/t000001000.py').read_text('utf8'))
selected=[n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in ['t000001000_x9901','t000001000_x9964','t000001000_x9974']]
counts['shop']=0
for name in ['t000001000_x9901','t000001000_x9964','t000001000_x9974']:
 for owns in [False,True]:
  for coins in [0,1,5]:
   record=[];state={'owns':owns,'coins':coins}
   def inventory(kind,id,compare,n,storage):return state['coins']>=n if id==1516492 else state['owns'] and storage
   def quantity(kind,id,n):state['coins']+=n;record.append(('charge',n))
   ns={'_':0,'ComparePlayerInventoryNumber':inventory,'ItemType':types.SimpleNamespace(Goods=3),'CompareType':types.SimpleNamespace(GreaterOrEqual=1),'GetEventFlag':lambda id:state['owns'],
       't000001000_x4':lambda action2:record.append(('message',action2)) or True,'t000001000_x0':lambda action1:types.SimpleNamespace(Get=lambda:0,Done=lambda:True),
       'PlayerEquipmentQuantityChange':quantity,'AwardItemLot':lambda id:record.append(('award',id)),'RequestSave':lambda _:None,'SetEventFlag':lambda *x:record.append(('flag',x)),
       'FlagState':types.SimpleNamespace(On=1,Off=0)}
   exec(compile(ast.Module(body=selected,type_ignores=[]),'shop76','exec'),ns)
   kwargs={'item1':3,'item2':1516392,'lot1':99051160,'action1':99051026} if name.endswith('9901') else {}
   ns[name](**kwargs)
   if owns:assert record==[('message',99051002)] and state['coins']==coins
   elif coins==0:assert record==[('message',99051001)]
   else:assert state['coins']==coins-1 and sum(x[0]=='charge' for x in record)==1
   counts['shop']+=1
report={'passed':True,'checks':counts,'hks_sha256':hashlib.sha256((W/'package/mod/action/script/c0000.hks').read_bytes()).hexdigest(),'game_tested':False}
(P/'reports/feedback-tests76.json').write_text(json.dumps(report,indent=2),'utf8')
print('FEEDBACK76_CHECKS',counts)
