-- Engine-independent controller. HKS/Lua 5.1 compatible; energy is integer ticks.
-- One card = 15 internal ticks = 160 original Cuphead damage. Parry = one card.
CupheadController = {}
function CupheadController.new(io, ammo)
    local s = {io=io, ammo=ammo, selected=1, energy=0, previous={},
        shot=0, charge=0, ex=0, dash=0, dashCooldown=0, airDashUsed=false,
        dashStarted=false, dashWait=0, dashMarkerLost=0,
        parry=0, parryMotion=0, parryCooldown=0, pinkLatched=false, super=-1, beam=0, beamPulses=0, enabled=false,
        aiming=false, aimReady=0, aimHold=0, pendingEx=nil, exActive=false, superStarted=false, markerLost=0, chargeSignaled=false}
    function s:chargeCue(active)
        if self.chargeSignaled~=active then
            self.chargeSignaled=active
            if self.io.chargeCue then self.io.chargeCue(active) end
        end
    end
    function s:cards() return math.floor((self.energy+0.000001) / 15) end
    function s:gain(n) self.energy=math.min(75, self.energy+n) end
    function s:reset()
        self:chargeCue(false)
        self.energy=0; self.selected=1; self.shot=0; self.charge=0; self.ex=0
        self.dash=0; self.dashCooldown=0; self.airDashUsed=false
        self.dashStarted=false; self.dashWait=0; self.dashMarkerLost=0
        self.parry=0; self.parryMotion=0; self.parryCooldown=0; self.pinkLatched=false
        self.aiming=false; self.aimReady=0; self.aimHold=0; self.pendingEx=nil
        self.super=-1; self.beam=0; self.beamPulses=0; self.exActive=false; self.superStarted=false; self.markerLost=0
        self.io.cancel()
    end
    function s:step(dt, input)
        dt=math.max(0,math.min(dt,0.1))
        local edge={}
        for _,key in ipairs({'fire','ex','super','dash','jump','parry','cycle','focus'}) do
            edge[key]=input[key] and not self.previous[key]
            self.previous[key]=input[key] or false
        end
        if not input.enabled or not input.alive then
            if self.enabled then self:reset(); self.io.hide() end
            self.enabled=false
            return
        end
        if not self.enabled then self:reset(); self.enabled=true end
        self.shot=math.max(-dt,self.shot-dt); self.ex=math.max(0,self.ex-dt)
        self.dashCooldown=math.max(0,self.dashCooldown-dt)
        self.parryCooldown=math.max(0,self.parryCooldown-dt)
        self.parry=math.max(0,self.parry-dt)
        self.aimReady=math.max(0,self.aimReady-dt)
        self.aimHold=math.max(0,self.aimHold-dt)
        if self.parryMotion>0 then
            self.parryMotion=math.max(0,self.parryMotion-dt)
            if self.parryMotion==0 then self.io.parryEnd(input.air) end
        end
        if not input.air and self.dash<=0 then self.airDashUsed=false end
        -- Hit counters are consumed by the adapter even on a parry-success frame.
        -- Credit them before that branch returns so simultaneous hits are not lost.
        if input.hit and self.super<0 then self:gain(input.hitEnergy or input.hitCount or 1) end
        if input.debugEnergy then self:gain(15) end
        -- Contact is evaluated before new input, so a late press cannot parry an old hit.
        if input.air and input.pink and not self.pinkLatched and self.parry>0 and not input.blocked then
            self:gain(15); self.parry=0; self.airDashUsed=false
            self.parryMotion=0
            self.io.parrySuccess()
            self.pinkLatched=true
            self.io.hud(self:cards(),self.selected)
            return
        end
        self.pinkLatched=input.pink or false
        if input.selected and self.ammo[input.selected] and input.selected~=self.selected then
            self:chargeCue(false)
            self.selected=input.selected;self.charge=0;self.shot=.08;self.pendingEx=nil
        end
        if input.blocked then
            self:chargeCue(false)
            if self.super>=0 or self.pendingEx or self.ex>0 or self.dash>0 or self.parryMotion>0 or self.aiming then self.io.cancel() end
            self.super=-1; self.dash=0; self.parry=0; self.parryMotion=0; self.charge=0
            self.dashStarted=false; self.dashWait=0; self.dashMarkerLost=0
            self.aiming=false; self.pendingEx=nil; self.aimHold=0; self.ex=0; self.exActive=false
            self.io.hud(self:cards(),self.selected)
            return
        end
        if self.super>=0 then
            self.super=self.super+dt
            if not self.superStarted and input.superReady then
                self.superStarted=true; self.super=0; self.markerLost=0
            end
            if not self.superStarted and self.super>=1.5 then
                self:gain(75); self.super=-1; self.io.actionFailed('super'); self.io.parryEnd(input.air)
            elseif self.superStarted and (self.super>=7.2 or self.markerLost>=.12) then
                self.super=-1; self.io.parryEnd(input.air)
            elseif self.superStarted and input.superReady then
                self.markerLost=0
                self.io.hover()
                self.beam=self.beam-dt
                if self.beam<=0.000001 and self.beamPulses<72 then
                    self.io.emit(9901300); self.beam=self.beam+0.1; self.beamPulses=self.beamPulses+1
                end
            elseif self.superStarted then self.markerLost=self.markerLost+dt
            end
            self.io.hud(self:cards(),self.selected)
            return
        end
        if self.exActive then
            if self.pendingEx and input.exReady then
                -- Commit only at the release marker. Interruptions before this
                -- point keep both complete cards and partial-card progress.
                self.io.emit(self.pendingEx); self.pendingEx=nil
                self.energy=self.energy-15
            end
            if self.ex<=0 then
                if self.pendingEx then self.io.actionFailed('ex') end
                self.pendingEx=nil; self.exActive=false; self.io.parryEnd(input.air)
            end
            self.io.hud(self:cards(),self.selected)
            return
        end
        -- Full super has priority when both skill buttons arrive on the same frame.
        if edge.super and self.energy<75 then self.io.denied('super')
        elseif edge.ex and self.energy<15 then self.io.denied('ex') end
        if edge.super and self.energy>=75 and self.dash<=0 then
            self:chargeCue(false)
            self.energy=self.energy-75; self.super=0; self.beam=0; self.beamPulses=0; self.charge=0; self.superStarted=false; self.markerLost=0
            self.parry=0; self.parryMotion=0; self.aiming=false; self.pendingEx=nil; self.io.superStart(input.air)
        elseif edge.ex and self.energy>=15 and self.ex<=0 and self.dash<=0 then
            self:chargeCue(false)
            self.ex=.9; self.shot=.2; self.charge=0
            self.aiming=false; self.aimHold=0; self.parry=0; self.parryMotion=0
            self.pendingEx=self.ammo[self.selected].ex_effect; self.exActive=true; self.io.exStart(input.air)
        elseif edge.dash and self.dash<=0 and self.dashCooldown<=0 and (not input.air or not self.airDashUsed) then
            self:chargeCue(false)
            self.dash=0.32; self.dashCooldown=0.45; self.parry=0; self.parryMotion=0; self.charge=0
            self.dashStarted=false; self.dashWait=0; self.dashMarkerLost=0
            self.aiming=false; self.pendingEx=nil
            if input.air then self.airDashUsed=true end
            self.io.dashStart(input.air)
        elseif edge.parry and not input.super and self.dash<=0 and self.parryCooldown<=0 then
            self:chargeCue(false);self.charge=0
            self.parry=.65; self.parryMotion=.70; self.parryCooldown=.76
            -- parryStart clears the native marker. A newly applied sensor after
            -- this press is valid even if the previous marker never went false.
            self.pinkLatched=false
            self.aiming=false; self.pendingEx=nil; self.io.parryStart(input.air)
        end
        if self.dash>0 then
            -- Native gesture selection is cached on state entry. Do not spend
            -- the root-motion interval while the adapter leaves the old pose.
            if not self.dashStarted then
                self.dashWait=self.dashWait+dt
                if input.dashReady then
                    self.dashStarted=true; self.dashMarkerLost=0
                elseif self.dashWait>=.5 then
                    self.dash=0; self.io.actionFailed('dash'); self.io.dashEnd(input.air)
                end
            else
                self.dash=self.dash-dt
                if input.dashReady then self.dashMarkerLost=0
                else self.dashMarkerLost=self.dashMarkerLost+dt end
                if self.dash<=0 or self.dashMarkerLost>=.08 then
                    self.dash=0; self.io.dashEnd(input.air)
                end
            end
            if self.dash>0 then self.io.dashTick() end
        end
        local shouldAim=not input.takeoff and self.super<0 and self.ex<=0 and self.dash<=0 and self.parryMotion<=0 and (input.fire or self.aimHold>0 or self.charge>0)
        if shouldAim and not self.aiming then self.aiming=true; self.aimReady=.08; self.io.aim(true)
        elseif not shouldAim and self.aiming then self.aiming=false; self.io.aim(false) end
        if not input.takeoff and input.aimAvailable~=false and self.super<0 and self.dash<=0 and self.parryMotion<=0 and self.ex<=0 and self.aimReady<=0 then
            local a=self.ammo[self.selected]
            if a.name=='Charge' then
                if input.fire and self.shot<=0 then
                    self.charge=self.charge+dt
                    self:chargeCue(self.charge>=(a.charge_seconds or .85) and true or 'charging')
                elseif not input.fire and self.charge>0 then
                    self.io.emit(self.charge>=(a.charge_seconds or .85) and 9901200 or a.effect)
                    self:chargeCue(false);self.charge=0; self.shot=a.interval;self.aimHold=.18
                end
            elseif input.fire and self.shot<=0 then
                self.io.emit(a.name=='Converge' and input.focus and 9901201 or a.effect)
                self.shot=self.shot+a.interval
            end
        end
        self.io.hud(self:cards(),self.selected)
    end
    return s
end
