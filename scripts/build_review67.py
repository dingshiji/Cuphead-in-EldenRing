from pathlib import Path
import hashlib,json
from lupa.lua51 import LuaRuntime
P=Path(__file__).resolve().parents[1];W=P/'work/feedback67';O=W/'package';W.mkdir(parents=True,exist_ok=True)
s=(P/'campaign-build/mod/action/script/c0000.hks').read_text('utf8')
old=(P/'src/combat_review64.lua').read_text('utf8');assert old in s
new=old.replace('shots={},snapshot=nil','shots={},snapshot=nil,battleSnapshots={},lastEmissions={}')
new=new.replace("        if next(self.bosses) then self.shots[id]=(self.shots[id] or 0)+1 end",'''        if next(self.bosses) then
            -- Snapshot at emission, not the next 100ms poll. Requests are never
            -- assumed to have applied until the live marker values change.
            local current=self.api.snapshot()
            if current~=self.snapshot then
                self:flushShots();self.snapshot=current;self:log('settings','at_emission')
            end
            self.shots[id]=(self.shots[id] or 0)+1
            for slot,boss in pairs(self.bosses) do
                self.lastEmissions[slot]={boss=boss,id=id,snapshot=current,time=self.time}
                self.battleSnapshots[slot]=current
            end
        end''')
a="""                self:flushShots();self:log('fight_end',not alive and 'player_dead' or not enabled and 'mode_exit' or (self.api.victory and self.api.victory()) and 'native_victory' or 'bar_closed_or_phase_changed',nil,{[slot]=id})"""
b="""                self:flushShots()
                local won=alive and enabled and self.api.victory and self.api.victory()
                local before=self.battleSnapshots[slot] or self.snapshot
                if won then
                    self:log('victory_settings','last_active_battle_settings',before,{[slot]=id})
                    local shot=self.lastEmissions[slot]
                    if shot and shot.boss==id then
                        self:log('last_emission',tostring(shot.id)..'@'..string.format('%.3f',shot.time),shot.snapshot,{[slot]=id})
                    end
                end
                self:log('fight_end',not alive and 'player_dead' or not enabled and 'mode_exit' or won and 'native_victory' or 'bar_closed_or_phase_changed',before,{[slot]=id})
                self.battleSnapshots[slot]=nil;self.lastEmissions[slot]=nil"""
assert a in new;new=new.replace(a,b)
a="""            if self.bosses[slot]~=id then self:log('fight_start','native_boss_bar',nil,{[slot]=id}) end"""
new=new.replace(a,a+"\n            self.battleSnapshots[slot]=snap")
assert new!=old;s=s.replace(old,new)
new=new.replace("self:log('settings',alive and 'applied' or 'inactive')","self:log('settings',alive and 'applied' or 'inactive',nil,bosses)")
new=new.replace('(key==3 and value>1) or (key==4 and value<20)','(key==3 and value~=21) or (key==4 and value~=31)')
new=new.replace("' -0.25' or ' +0.25'","' lower_1.5_step' or ' higher_1.5_step'")
# Replace the controller again after incorporating geometric steps.
a=s.index('-- Pure controller for combat telemetry');b=s.index('local function CupheadMultiplier64',a)
s=s[:a]+new+'\n'+s[b:]
s=s.replace('    for value=1,20 do\n        if value~=4 and CupheadHas(9930000','    for value=1,31 do\n        if value~=4 and CupheadHas(9930000')
s=s.replace('local function CupheadSnapshot64()', '''local function CupheadMultiplierFactor67(code)
    if code>=21 and code<=31 then return 1.5^(code-25) end
    return code/4
end
local function CupheadSnapshot64()''')
s=s.replace('tostring(CupheadMultiplier64(i)/4)','string.format("%.6f",CupheadMultiplierFactor67(CupheadMultiplier64(i)))')
(P/'src/combat_review67.lua').write_text(new,'utf8')
LuaRuntime().execute('assert(loadstring(...))',s)
p=O/'mod/action/script/c0000.hks';p.parent.mkdir(parents=True,exist_ok=True);p.write_text(s,'utf8')
(W/'hks-build.json').write_text(json.dumps({'passed':True,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'game_tested':False},indent=2),'utf8')
print('REVIEW67_STAGED: pre-reward victory and emission snapshots')
