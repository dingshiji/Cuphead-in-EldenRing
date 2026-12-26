from repair64_common import *
from lupa.lua51 import LuaRuntime
baseline()
s=(R/'mod/action/script/c0000.hks').read_text('utf8')
def patch(a,b,n=1):
    global s
    assert s.count(a)==n,(a[:80],s.count(a),n)
    s=s.replace(a,b)
# Change only the committed toggle-item exit. Flight has already released its
# gesture, movement and gravity ownership. Dialogue/death exits never jump.
patch("        ExecEventAllBody('W_FallStart')\n        CupheadTrace('plane60: returned to ground form / native fall start');return false",
      "        CupheadCancel();CupheadJump()\n        CupheadTrace('plane64: returned to ground form / native exit hop');return false")
patch('local Cuphead=','local CupheadRecord64=function(id) end\nlocal Cuphead=')
patch('    emit=function(id)\n','    emit=function(id)\n        CupheadRecord64(id)\n',2)
patch("    hover=function() end, -- TAE flag 27 disables gravity throughout the beam clip.",'''    shieldSuper=function()
        CupheadClear(9970000);CupheadAdd(9970000)
        CupheadTrace('super64: invincible and double damage 10 seconds')
        CupheadRecord64(9970000)
    end,
    hover=function()
        local locked=GetVariable('IsLockon')==true
        SetVariable('IsEnableLookAt',locked)
        SetVariable('IsEnableLockonLookAt',locked)
        if locked then act(SetTurnSpeed,0);act(TurnToLockonTargetImmediately,0) end
    end, -- Native TAE 238 owns vertical projectile aim; no custom laser.''')
# Adapt the existing controller without replacing its verified hit/card logic.
anchor='        if edge.super and self.energy>=75 and self.dash<=0 then'
patch(anchor,'''        if edge.super and input.shieldSuper and self.energy>=75 and self.dash<=0 then
            self:chargeCue(false);self.charge=0
            self.energy=self.energy-75;self.io.shieldSuper()
        elseif edge.super and self.energy>=75 and self.dash<=0 then''')
patch('    Cuphead:step(dt,input)','    input.shieldSuper=CupheadHas(9970001) and CupheadHas(9970002)\n    Cuphead:step(dt,input)')
logic=(PROJECT/'src/combat_review64.lua').read_text('utf8')+'\n'+(PROJECT/'src/combat_review_adapter64.lua').read_text('utf8')
patch('local OriginalUpdate=Update',logic+'\nlocal OriginalUpdate=Update')
patch('    CupheadCampaign:step(dt,enabled,env(GetHP)>0)', '''    CupheadCampaign:step(dt,enabled,env(GetHP)>0)
    CupheadReview:step(dt,enabled,env(GetHP)>0,nativeBusy,Flight.active,Cuphead.selected)
    if not enabled or env(GetHP)<=0 then CupheadClear(9970000) end''')
LuaRuntime().execute('assert(loadstring(...))',s)
stage('mod/action/script/c0000.hks',s.encode('utf8'))
# Extend the existing foreground-only helper. IPC consists only of four counters.
ps=(R/'support/Cuphead-Audio.ps1').read_text('utf-8-sig')
anchor="$voice=$null";assert ps.count(anchor)==1
ps=ps.replace(anchor,"""$combatKeysFile=Join-Path $project 'reports/combat-keys64.txt'
$combatKeysSequence=@(0L,0L,0L,0L);$combatKeysHeld=@($false,$false,$false,$false)
[IO.File]::WriteAllText($combatKeysFile,'0 0 0 0')
"""+anchor)
anchor='  $debugHeld=$held';assert ps.count(anchor)==1
ps=ps.replace(anchor,anchor+"""
  [uint32]$combatForegroundPid=0
  [void][CupheadDebugKeys]::GetWindowThreadProcessId([CupheadDebugKeys]::GetForegroundWindow(),[ref]$combatForegroundPid)
  $combatForeground=Get-Process -Id $combatForegroundPid -ErrorAction SilentlyContinue
  $combatKeysChanged=$false
  for($combatKey=0;$combatKey -lt 4;$combatKey++) {
   $combatHeld=([CupheadDebugKeys]::GetAsyncKeyState(0x70+$combatKey) -band 0x8000) -ne 0
   if($running -and $combatForeground -and $combatForeground.ProcessName -eq 'eldenring' -and $combatHeld -and -not $combatKeysHeld[$combatKey]) {
    $combatKeysSequence[$combatKey]++;$combatKeysChanged=$true
   }
   $combatKeysHeld[$combatKey]=$combatHeld
  }
  if($combatKeysChanged){[IO.File]::WriteAllText($combatKeysFile,($combatKeysSequence -join ' '))}
""")
stage('support/Cuphead-Audio.ps1',ps.encode('utf-8-sig'))
dump_json(PROJECT/'reports/hks64.json',{'passed':True,'hks_sha256':sha(O/'mod/action/script/c0000.hks'),'hotkeys':{'F1':'shelter -1','F2':'shelter +1','F3':'current ground normal -0.25','F4':'current ground normal +0.25'},'telemetry':'reports/boss-combat64.tsv','plane_exit':'native jump at committed item toggle','new_super_seconds':10,'game_tested':False})
print('HKS64_STAGED',flush=True)
