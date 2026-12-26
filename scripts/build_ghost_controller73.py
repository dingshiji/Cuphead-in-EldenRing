"""Stage ghost cast transaction in campaign and Boss controllers."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
P=Path(__file__).resolve().parents[1];W=P/'work/feedback73'
for label,root in [('campaign',W/'package'),('boss',W/'boss-package/runtime')]:
    path=root/'mod/action/script/c0000.hks'
    source=W/(label+'-before-ghost-controller.hks')
    if not source.exists():source.write_bytes(path.read_bytes())
    s=source.read_text('utf8')
    def replace(a,b):
        global s
        assert s.count(a)==1,(label,a[:100],s.count(a))
        s=s.replace(a,b)
    replace('function s:reset()','function s:reset()\n        self.ghostCast=nil')
    replace('if input.blocked then\n','if input.blocked then\n            if self.ghostCast then self.io.cancel();self.ghostCast=nil end\n')
    replace('        if self.super>=0 then\n', '''        if self.ghostCast then
            local cast=self.ghostCast
            cast.time=cast.time+dt
            if not cast.committed and input.ghostReady and self.energy>=75 then
                -- Only animation-owned release readiness can commit a cast.
                -- The emitter reports rejection explicitly; no card loss then.
                if self.io.ghostEmit(cast.mugman)~=false then
                    self.energy=self.energy-75;cast.committed=true
                else
                    self.io.actionFailed('ghost');self.io.cancel();self.ghostCast=nil
                end
            end
            if self.ghostCast and cast.time>=2.1 then
                if not cast.committed then self.io.actionFailed('ghost') end
                self.ghostCast=nil;self.io.parryEnd(input.air)
            end
            self.io.hud(self:cards(),self.selected)
            return
        end

        if self.super>=0 then
''')
    replace('if edge.super and input.shieldSuper and self.energy>=75 and self.dash<=0 then', '''if edge.super and input.ghostSuper and self.energy>=75 and self.dash<=0 then
            self:chargeCue(false);self.charge=0;self.parry=0;self.parryMotion=0
            self.aiming=false;self.aimHold=0;self.pendingEx=nil;self.exActive=false
            self.ghostCast={time=0,committed=false,mugman=input.mugman or false}
            self.io.ghostStart(input.air)
            self.io.hud(self:cards(),self.selected)
            return
        elseif edge.super and input.shieldSuper and self.energy>=75 and self.dash<=0 then''')
    replace('    exStart=function() CupheadBeginSkill(\'ex\',8) end,', '''    ghostStart=function(air)
        CupheadBeginSkill('ghost',111)
        CupheadActionAir=air;CupheadTakeoff=0
    end,
    ghostEmit=function(mugman)
        local source=9901300
        local variants=CupheadCampaign:variants(9901300) or CupheadDamageVariants[9901300]
        if variants and #variants>0 then source=variants[math.random(1,#variants)][1] end
        local pair=CupheadGhostEffects73[source]
        if not pair then CupheadTrace('ghost73 missing calibration '..tostring(source));return false end
        local effect=pair[mugman and 2 or 1]
        CupheadClear(effect);CupheadAdd(effect);CupheadRecord64(effect)
        CupheadTrace('ghost73 release variant='..(mugman and 'mugman' or 'cuphead'))
        return true
    end,
    exStart=function() CupheadBeginSkill('ex',8) end,''')
    replace('    CupheadClear(9900212);CupheadClear(9900213);CupheadClear(9900214)',
            '    CupheadClear(9900212);CupheadClear(9900213);CupheadClear(9900214);CupheadClear(9973220)')
    replace("    input.superReady=CupheadAction=='super'", "    input.ghostReady=CupheadAction=='ghost' and not CupheadPendingPose and CupheadHas(9973220)\n    input.superReady=CupheadAction=='super'")
    replace('(input.superReady or input.exReady)','(input.superReady or input.exReady or input.ghostReady)')
    replace('    input.shieldSuper=CupheadHas(9970001) and CupheadHas(9970002)',
            '    input.ghostSuper=CupheadHas(9973201) and CupheadHas(9973202)\n    input.mugman=CupheadHas(9973200)\n    input.shieldSuper=CupheadHas(9970001) and CupheadHas(9970002)')
    replace('local Cuphead=CupheadController.new({',(P/'work/ghost73/emitters.lua').read_text('utf8')+'\nlocal Cuphead=CupheadController.new({')
    LuaRuntime().execute('assert(loadstring(...))',s)
    path.write_text(s,'utf8')
    print('GHOST_CONTROLLER73',label,'staged; emitters/native ghost behavior still pending')
