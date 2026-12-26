-- Pure controller for combat telemetry and edge-triggered tuning commands.
CupheadReview64={}
function CupheadReview64.new(api)
    local s={api=api,time=0,poll=0,flush=0,keys=nil,cooldown=0,bosses={},shots={},snapshot=nil}
    function s:log(kind,detail,snapshot,bosses)
        self.api.log(self.time,kind,detail or '',snapshot or self.snapshot or '',bosses or self.bosses)
    end
    function s:flushShots()
        for id,count in pairs(self.shots) do self:log('attacks',tostring(id)..'='..tostring(count)) end
        self.shots={};self.flush=0
    end
    function s:shot(id)
        if next(self.bosses) then self.shots[id]=(self.shots[id] or 0)+1 end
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
                            if (key==3 and value>1) or (key==4 and value<20) then
                                self.api.command(9970030+category*2+key-3)
                                self:log('adjust_request','normal '..tostring(category)..(key==3 and ' -0.25' or ' +0.25'))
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
            self:log('settings',alive and 'applied' or 'inactive')
        end
        for slot,id in pairs(self.bosses) do
            if bosses[slot]~=id then
                self:flushShots();self:log('fight_end',not alive and 'player_dead' or not enabled and 'mode_exit' or (self.api.victory and self.api.victory()) and 'native_victory' or 'bar_closed_or_phase_changed',nil,{[slot]=id})
            end
        end
        for slot,id in pairs(bosses) do
            if self.bosses[slot]~=id then self:log('fight_start','native_boss_bar',nil,{[slot]=id}) end
        end
        self.bosses=bosses;self.flush=self.flush+.1
        if self.flush>=1 then self:flushShots() end
    end
    return s
end
