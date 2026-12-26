-- Pure controller for combat telemetry and edge-triggered tuning commands.
CupheadReview64={}
function CupheadReview64.new(api)
    local s={api=api,time=0,poll=0,flush=0,keys=nil,cooldown=0,bosses={},shots={},snapshot=nil,battleSnapshots={},lastEmissions={}}
    function s:log(kind,detail,snapshot,bosses)
        self.api.log(self.time,kind,detail or '',snapshot or self.snapshot or '',bosses or self.bosses)
    end
    function s:flushShots()
        for id,count in pairs(self.shots) do self:log('attacks',tostring(id)..'='..tostring(count)) end
        self.shots={};self.flush=0
    end
    function s:shot(id)
        if next(self.bosses) then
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
        end
    end
    function s:step(dt,enabled,alive,busy,flight,weapon)
        self.time=self.time+dt;self.poll=self.poll-dt;self.cooldown=math.max(0,self.cooldown-dt)
        if self.poll>0 then return end
        self.poll=.1
        local keys=self.api.keys()
        if keys then
            if self.keys then
                for key=1,4 do
                    if keys[key]>self.keys[key] and self.cooldown<=0 and enabled and alive and not busy then
                        local category=weapon and weapon>=1 and weapon<=6 and weapon-1 or nil
                        if key<=2 then
                            local level=self.api.level()
                            if (key==1 and level>0) or (key==2 and level<32) then
                                self.api.command(9970019+key);self:log('adjust_request',key==1 and 'shelter-1' or 'shelter+1')
                            end
                        elseif not flight and category then
                            local value=self.api.multiplier(category*2)
                            if (key==3 and value~=21) or (key==4 and value~=31) then
                                self.api.command(9970030+category*2+key-3)
                                self:log('adjust_request','normal '..tostring(category)..(key==3 and ' lower_1.5_step' or ' higher_1.5_step'))
                            end
                        end
                        self.cooldown=.4
                    end
                end
            end
            self.keys=keys -- Always consume inputs during menus/death/flight; never replay later.
        end
        local bosses=(enabled and alive) and self.api.bosses() or {}
        local snap=self.api.snapshot()
        if snap~=self.snapshot then
            self:flushShots()
            self.snapshot=snap
            self:log('settings',alive and 'applied' or 'inactive',nil,bosses)
        end
        for slot,id in pairs(self.bosses) do
            if bosses[slot]~=id then
                self:flushShots()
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
                self.battleSnapshots[slot]=nil;self.lastEmissions[slot]=nil
            end
        end
        for slot,id in pairs(bosses) do
            if self.bosses[slot]~=id then self:log('fight_start','native_boss_bar',nil,{[slot]=id}) end
            self.battleSnapshots[slot]=snap
        end
        self.bosses=bosses;self.flush=self.flush+.1
        if self.flush>=1 then self:flushShots() end
    end
    return s
end
