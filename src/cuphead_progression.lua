-- Campaign-only progression. Save persistence belongs to native defeat flags.
CupheadProgression = {}
function CupheadProgression.new(api, config, variants)
    local self={api=api,config=config,groups=variants,timer=0,layers=0,context=0,enabled=false}
    function self:clear()
        for n=0,self.config.maxLayers do self.api.clear(self.config.growth+n) end
        for n=0,#self.config.bosses do self.api.clear(self.config.normalizer+n) end
        self.layers=0;self.context=0;self.enabled=false;self.timer=0
    end
    function self:step(dt,enabled,alive)
        if not enabled or not alive then
            if self.enabled then self:clear() end
            return
        end
        self.timer=self.timer-dt
        if self.enabled and self.timer>0 then return end
        if not self.enabled then self:clear() end
        self.timer=.1
        local layers=0
        local context=0
        local contexts=0
        for index,boss in ipairs(self.config.bosses) do
            if self.api.has(boss.rewardMarker) then layers=layers+boss.reward end
            if self.api.has(boss.contextMarker) then context=index;contexts=contexts+1 end
        end
        -- Expiring map markers can overlap during a warp. Never combine bosses.
        if contexts>1 then context=0 end
        layers=math.min(self.config.maxLayers,math.max(0,layers))
        if not self.enabled or self.layers~=layers or self.context~=context then
            self.api.clear(self.config.growth+self.layers)
            self.api.clear(self.config.normalizer+self.context)
            self.api.log('campaign layers='..layers..' context='..context)
        end
        self.layers=layers;self.context=context;self.enabled=true
        -- Timed effects expire if the controller stops during a map/load transition.
        self.api.add(self.config.growth+layers)
        self.api.add(self.config.normalizer+context)
    end
    function self:variants(id)
        if not self.enabled then return nil end
        local group=self.groups[self.context]
        return group and group[id]
    end
    return self
end
