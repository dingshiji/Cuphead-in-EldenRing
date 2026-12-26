from pathlib import Path
import json,hashlib
P=Path(__file__).resolve().parents[1]
s=(P/'scripts/test_actions66.py').read_text('utf8')
a=s.index('# Regression');b=s.index('result=',a)
s=s[:a]+"baseline='exit regression previously verified'\n"+s[b:]
exec(compile(s.replace('feedback66','feedback72').replace('action-tests66','action-tests72'),'regression72','exec'))
ns['mock']+='''
function TestNativeWeapons72()
 local count=0
 local function check(v,m) assert(v,m);count=count+1 end
 effects[9900000]=true;hp=100;pressed={};damaged=false;falling=false
 interactionNode46=nil;pendingEvent46=false;weaponCategory=9900
 for i=1,40 do Update() end
 TestCardState59(45)
 for _,cat in ipairs({0,1,100,249,9899,9906}) do
  weaponCategory=cat;pressed={}
  for i=1,8 do Update() end
  check(ExecAttack()=='vanilla','native attack category '..cat)
  check(ExecMagic()=='vanilla','native casting category '..cat)
  check(ExecRideAttack()=='native ride attack','native riding category '..cat)
  local before=#fired
  pressed={[ACTION_ARM_R1]=true,[ACTION_ARM_R2]=true,[ACTION_ARM_L2]=true,[ACTION_ARM_L1]=true}
  for i=1,120 do Update() end
  check(#fired==before,'no custom emission from original weapon')
  check(TestCardState59()==45,'switching/native inputs do not spend cards')
  for id=9907000,9907099 do check(not effects[id],'native FP not overridden') end
  pressed={}
 end
 for cat=9900,9905 do
  weaponCategory=cat;Update()
  check(ExecAttack()==FALSE,'custom attack owns category '..cat)
  check(ExecMagic()==FALSE,'custom fire owns category '..cat)
  check(TestCardState59()==45,'cards survive return to custom weapons')
 end
 weaponCategory=9900;pressed={[ACTION_ARM_R1]=true}
 for i=1,60 do Update() end
 weaponCategory=100;local before=#fired;Update()
 for i=1,60 do Update() end
 check(#fired==before,'switch during held shooting stops emissions')
 check(ExecAttack()=='vanilla','native attacks restored during held switch')
 return count
end
'''
lua,_=ns['runtime'](raw)
count=lua.globals().TestNativeWeapons72()
# Confirm the same fixture catches installed71's blanket interception.
old=(P/'campaign-build/mod/action/script/c0000.hks').read_text('utf8')+raw[raw.index('function TestCardState59(value)'):]
lua,_=ns['runtime'](old)
try:lua.globals().TestNativeWeapons72()
except Exception as e:
 assert 'native attack category' in str(e),str(e)
else:raise AssertionError('installed71 must reproduce native attack interception')
report=json.loads((P/'reports/action-tests72.json').read_text('utf8'))
report['native_weapon_checks']=count;report['old_revision_failure_reproduced']=True
(P/'reports/action-tests72.json').write_text(json.dumps(report,indent=2),'utf8')
print('NATIVE_WEAPONS72_OK',count)
