"""Independent new-campaign balance experiment. Never writes existing save/assets."""
from er_data import *
from copy import deepcopy
from soulstruct.dcx import oodle
from soulstruct.eldenring.events import EMEVD
from lupa.lua51 import LuaRuntime
import hashlib,shutil,math
from tuning67 import factor
from tuning54 import CATEGORIES
import repair64_common as common
oodle.LOAD_DLL(str(GAME/'oo2core_6_win64.dll'))
P=PROJECT;R=P/'campaign-build';O=P/'balance75-build';W=P/'work/balance75';W.mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
read=lambda p:json.loads(p.read_text('utf-8-sig'))
dump=lambda p,v:p.write_text(json.dumps(v,ensure_ascii=False,indent=2),'utf8')
m=read(R/'manifest.json');assert m['revision']=='campaign-preview-74'
assert not O.exists(),'Separate package already exists; do not rebuild over a live experiment'
before={r['path']:sha(R/r['path']) for k in ['files','helpers','bootstrap'] for r in m[k]}
for k in ['files','helpers','bootstrap']:
 for row in m[k]:
  src=R/row['path'];assert sha(src)==row['sha256'];dst=O/row['path'];dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dst)
evidence=read(W/'evidence.json')
victory=[f for f in evidence['fights'] if f['reason']=='native_victory']
assert len(victory)==8
# Measured long-running configuration, corroborated by saved slot1; no slot is modified.
defaults=[0,0,0,0,12,8,4,9,0,0,6,0,10,0,0,10,0,0]
assert evidence['slots'][1]['raw']==defaults
reg=read_regulation(R/'mod/regulation.bin');old={e.name:e.data for e in reg.entries}
se,sp=read_param(reg,'SpEffectParam');raw=bytearray(se.data)
count=struct.unpack_from('<H',raw,10)[0];positions={i:p for i,_,p,_ in [struct.unpack_from('<iiqq',raw,64+j*24) for j in range(count)]}
fields=['physicsAttackRate','magicAttackRate','fireAttackRate','thunderAttackRate','darkAttackRate']
curve=[]
for n in range(33):
 # Start modestly; by old layer11 recover the commonly used +10-layer setting.
 bonus=1+9*min(n/11,1);new=(1+.2*(n+bonus))**2;id=9905600+n
 r=deepcopy(sp[id]);oldrate=r[fields[0]]
 for field in fields:
  assert abs(r[field]-(1+.2*n)**2)<.0001,(id,field,r[field])
  r[field]=new
 p=positions[id];assert list(positions.values()).count(p)==1
 raw[p:p+912]=bytes(r)
 curve.append({'layers':n,'old':oldrate,'new':new,'extra_vs_old':new/oldrate,'equivalent_old_layer':n+bonus})
se.data=bytes(raw);common.O=O;common.write_reg64(reg)
check=read_regulation(O/'mod/regulation.bin')
for e in check.entries:
 if e.name!=se.name:assert e.data==old[e.name],e.name
cs=read_param(check,'SpEffectParam')[1]
for i,r in sp.rows.items():
 if not 9905600<=i<=9905632:assert bytes(cs[i])==bytes(r),i
assert all(curve[i]['new']<curve[i+1]['new'] for i in range(32))
# Once per new character, write the same ordinary saved tuning flags used by menus.
ev=EMEVD.from_path(R/'mod/event/common.emevd.dcx');event=99007975;flag=990895
assert event not in ev.events
assert str(flag) not in ev.to_numeric(),'Initialization flag already used'
lines=['    DisableNetworkSync()',f'    if FlagEnabled({flag}):','        End()', '    MAIN.Await(CharacterHasSpecialEffect(PLAYER, 9900000))']
for index,value in enumerate(defaults):
 for bit in range(5):lines.append(f'    {"EnableFlag" if value&(1<<bit) else "DisableFlag"}({990600+index*5+bit})')
lines.extend([f'    EnableFlag({flag})','    SaveRequest()'])
source='from soulstruct.eldenring.events import *\nfrom soulstruct.eldenring.events.instructions import *\nfrom soulstruct.eldenring.game_types import *\n@ContinueOnRest(0)\ndef Constructor():\n    RunEvent(99007975)\n@RestartOnRest(99007975)\ndef Defaults():\n'+'\n'.join(lines)+'\n'
(W/'defaults.evs.py').write_text(source,'utf8')
gen=EMEVD.from_evs_string(source,map_name='balance75');ev.events[event]=gen.events[event]
ev.events[0].instructions=deepcopy(gen.events[0].instructions)+ev.events[0].instructions
for i,ins in enumerate(ev.events[0].instructions):
 for rep in ins.event_arg_replacements:rep.instruction_line=i
dest=O/'mod/event/common.emevd.dcx';dest.write_bytes(bytes(ev));roundtrip=EMEVD.from_path(dest)
assert roundtrip.events[event].to_numeric()==gen.events[event].to_numeric()
for i,e in EMEVD.from_path(R/'mod/event/common.emevd.dcx').events.items():
 if i!=0:assert roundtrip.events[i].to_numeric()==e.to_numeric()
# Keep the proven snapshot/victory logic, but separate this experiment's logs/counters.
hks=O/'mod/action/script/c0000.hks';s=hks.read_text('utf8')
s=s.replace('/campaign-build/','/balance75-build/').replace('boss-combat66.tsv','boss-combat75.tsv')
s=s.replace("CupheadReviewSession64=tostring(os.time())","CupheadReviewSession64='balance75:'..string.format('%.0f',os.time())")
s=s.replace("CupheadHas(9970001) and 'invincibility' or 'laser'","CupheadHas(9973201) and 'giant_ghost' or (CupheadHas(9970001) and 'invincibility' or 'laser')")
LuaRuntime().execute('assert(loadstring(...))',s);hks.write_text(s,'utf8')
profile=O/'campaign.me3';profile.write_text(profile.read_text('utf8').replace('ER_Cuphead_Campaign.sl2','ER_Cuphead_Balance75.sl2'),'utf8')
for k in ['files','helpers','bootstrap']:
 for row in m[k]:row['sha256']=sha(O/row['path']);row['bytes']=(O/row['path']).stat().st_size
m.update(revision='campaign-balance-75',savefile='ER_Cuphead_Balance75.sl2',game_tested=False)
m['balance75']={'curve':curve,'defaults':defaults,'source':'8 victory receipts and matching saved tuning; not measured DPS','percent_damage_unchanged':True}
dump(O/'manifest.json',m)
# Separate launcher with its own fresh-save initializer. Lock the old campaign throughout.
launcher=(P/'scripts/Start-CupheadCampaign.ps1').read_text('utf-8-sig')
launcher=launcher.replace("'campaign-build'","'balance75-build'").replace('ER_Cuphead_Campaign.sl2','ER_Cuphead_Balance75.sl2').replace('Campaign-SaveIO.ps1','Balance75-SaveIO.ps1').replace('last-campaign-launch.json','last-balance75-launch.json')
# Seed filename intentionally remains the established empty campaign seed.
launcher=launcher.replace('bootstrap/ER_Cuphead_Balance75.sl2','bootstrap/ER_Cuphead_Campaign.sl2')
anchor="@('ER0000.sl2','ER0000.sl2.bak',"
launcher=launcher.replace(anchor,"@('ER_Cuphead_Campaign.sl2','ER_Cuphead_Campaign.sl2.bak','ER0000.sl2','ER0000.sl2.bak',")
launcher=launcher.replace("Write-Host '茶杯头完整流程预览：", "Write-Host '新档数值实验75（独立存档、独立成长）：")
io=(P/'scripts/Campaign-SaveIO.ps1').read_text('utf-8-sig').replace('ER_Cuphead_Campaign.sl2','ER_Cuphead_Balance75.sl2')
io=io.replace(anchor,"@('ER_Cuphead_Campaign.sl2','ER_Cuphead_Campaign.sl2.bak','ER0000.sl2','ER0000.sl2.bak',")
(P/'scripts/Balance75-SaveIO.ps1').write_text(io,'utf-8-sig')
(P/'scripts/Start-CupheadBalance75.ps1').write_text(launcher,'utf-8-sig')
(P/'Play-Cuphead-New-Campaign.cmd').write_bytes(b'@echo off\r\n"C:\\Program Files\\PowerShell\\7\\pwsh.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\\Start-CupheadBalance75.ps1"\r\nif errorlevel 1 pause\r\n')
for path,digest in before.items():assert sha(R/path)==digest,path
dump(P/'reports/balance75-build.json',{'passed':True,'existing_campaign_assets_unchanged':True,'live_save_writes':False,'game_tested':False,'curve':curve,'initial_tuning':[{'name':name,'value':factor(raw)} for (name,_),raw in zip(CATEGORIES,defaults)],'victory_records':8})
print('BALANCE75_BUILT; independent package/save/entry; existing campaign untouched')
