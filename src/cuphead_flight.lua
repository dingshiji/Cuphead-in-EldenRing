-- Aircraft state/input logic. Native collision and projectile behavior require game tests.
CupheadFlightController={}
local Flight=CupheadFlightController
Flight.__index=Flight
local gestures={9,10,20,21,22,23,24,25,30,40,41,50,51,52,53,55,60,70,71,72,73,5,54,80,90,91,92}
function Flight.new(io)
    return setmetatable({io=io,active=false,landing=false,weapon=1,mini=false,
        shot=0,shrinkGuard=0,shrinkCooldown=0,super=0,superPulses=0,exPending=0,
        exWeapon=1,exWait=0,bombWave=0,bombWaveTime=0,superPulseTime=0,unconfirmed=0,
        superIntro=0,superRecovery=0,superSensor=0,superContactLatched=false,
        previous={},gesture=nil,direction=nil,markerWait=0,transition=0,visualTime=0,takeoff=0},Flight)
end
function Flight:stop(reason)
    if self.active then
        -- Yield gesture ownership BEFORE the engine receives its fall/item event.
        -- Otherwise our gesture callbacks can swallow the outgoing transition.
        self.active=false
        if self.super>0 or self.superPulses>0 or self.superRecovery>0 then self.io.log('plane super cancelled') end
        self.io.speed(1);self.io.shrinkGuard(false);self.io.superGuard(false)
        self.io.superVisual('off')
        self.io.leave(reason)
    end
    self.active=false;self.landing=false;self.mini=false;self.gesture=nil;self.direction=nil
    self.shrinkGuard=0 -- Cooldown survives toggling the aircraft item.
    self.super=0;self.exPending=0;self.superPulses=0;self.superPulseTime=0
    self.superIntro=0;self.superRecovery=0;self.superSensor=0;self.superContactLatched=false
    self.bombWave=0;self.bombWaveTime=0;self.exWait=0;self.shot=0
    self.previous={};self.unconfirmed=0;self.takeoff=0;self.visualTime=0
end
function Flight:toggle(allowed)
    if not allowed then return false end
    if self.active then
        self.landing=not self.landing
        self.io.log(self.landing and 'flight landing requested' or 'flight landing cancelled')
    else
        self.active=true;self.landing=false;self.takeoff=.4;self.shot=.2
        self.gesture=nil;self.direction=nil;self.markerWait=.8;self.mini=false;self.visualTime=0
        self.previous={};self.unconfirmed=0;self.io.enter();self.io.log('flight entered')
    end
    return true
end
function Flight:step(dt,i)
    if not self.active then return false end
    dt=math.min(.1,math.max(0,dt))
    if not i.enabled or not i.alive or i.mounted or i.thrown or i.ladder then
        self:stop('flight interrupted');return false
    end
    local edge={}
    for _,key in ipairs({'cycle','ex','super','shrink'}) do edge[key]=i[key] and not self.previous[key];self.previous[key]=i[key] end
    if i.debugEnergy then self.io.addEnergy(15) end
    if (i.hitEnergy or 0)>0 then self.io.addEnergy(i.hitEnergy) end
    -- Preserve the fractional shot clock: resetting to .07 quantizes fire rate
    -- differently at 30/60/120 fps. Never accumulate a burst while not shooting.
    self.shot=math.max(-dt,self.shot-dt)
    self.shrinkCooldown=math.max(0,self.shrinkCooldown-dt)
    if self.shrinkGuard>0 then
        self.shrinkGuard=math.max(0,self.shrinkGuard-dt)
        if self.shrinkGuard<=0 then self.io.shrinkGuard(false) end
    end
    self.visualTime=self.visualTime-dt
    local superActive=self.super>0 or self.superIntro>0 or self.superPulses>0 or self.superRecovery>0
    local mini=not not (i.shrink and not superActive and not self.landing and not i.menu and not i.damaged)
    if mini and edge.shrink and i.ready and self.shrinkCooldown<=0 then
        self.shrinkGuard=.25;self.shrinkCooldown=1
        self.io.shrinkGuard(true);self.io.log('plane shrink guard 0.25s')
    end
    if (not mini or i.menu or i.damaged) and self.shrinkGuard>0 then
        self.shrinkGuard=0;self.io.shrinkGuard(false)
    end
    if mini~=self.mini then
        self.mini=mini;self.visualTime=0
        if self.io.smoke then self.io.smoke() end
    end
    if mini or i.menu or self.landing then self.exPending=0 end
    -- Do not create the delayed second bomb wave after shrinking. Already-fired
    -- bombs remain in the world; the miniature itself has only its small gun.
    if mini then self.bombWave=0;self.bombWaveTime=0 end
    if self.visualTime<=0 then self.io.visual(self.mini);self.visualTime=.2 end
    if edge.cycle and not self.mini and not i.menu and not superActive and self.exPending<=0 and self.bombWave==0 then
        self.weapon=3-self.weapon;self.io.log('flight weapon '..self.weapon)
    end
    if self.landing and i.grounded and self.takeoff<=0 then self:stop('flight landed');return true end
    if i.damaged then self.exPending=0;self.shot=math.max(self.shot,.15) end
    -- Aircraft has no parry. LB is exclusively the aircraft weapon switch.
    if not self.mini and not i.menu and not i.damaged and not self.landing and self.bombWave==0 then
        if edge.super and not superActive and self.io.energy()>=75 then
            -- Spending occurs only on confirmed flight animation, never on button press alone.
            if i.ready then
                self.exPending=0;self.io.addEnergy(-75);self.super=3;self.superIntro=.45
                self.superSensor=0;self.superContactLatched=i.superContact or false
                self.io.superGuard(true);self.io.superVisual('bomb');self.io.log('plane super armed')
            end
        elseif edge.ex and not superActive and self.exPending<=0 and self.io.energy()>=15 then
            self.exPending=.18;self.exWait=0;self.exWeapon=2 -- RT always launches the one-card small-bomb EX.
        end
    end
    if self.bombWave>0 then
        self.bombWaveTime=self.bombWaveTime-dt
        if self.bombWaveTime<=0 then self.io.emit(9900612);self.bombWave=0 end
    end
    if self.exPending>0 then
        self.exWait=self.exWait+dt
        self.exPending=math.max(.001,self.exPending-dt)
        if self.exWait>.65 then self.exPending=0 end
        if self.exPending>0 and self.exPending<=.001 and i.ready and not i.damaged and not i.menu and not self.mini then
            if self.io.energy()>=15 then
                self.io.emit(self.exWeapon==1 and 9900602 or 9900611);self.io.addEnergy(-15)
                if self.exWeapon==2 then self.bombWave=1;self.bombWaveTime=.1 end
                self.shot=math.max(self.shot,.2)
            end
            self.exPending=0
        end
    end
    if self.superRecovery>0 then
        self.superRecovery=math.max(0,self.superRecovery-dt)
        if self.superRecovery<=0 then self.io.superGuard(false) end
    end
    if self.superIntro>0 then
        self.superIntro=math.max(0,self.superIntro-dt)
        if self.superIntro<=0 then self.io.log('plane super countdown') end
    elseif self.super>0 then
        self.super=self.super-dt
        self.superSensor=self.superSensor-dt
        if self.superSensor<=0 then self.io.emit(9900621);self.superSensor=self.superSensor+.05 end
        if self.super<=0 or (i.superContact and not self.superContactLatched) or i.damaged then
            self.super=0;self.superPulses=4;self.superPulseTime=0
            self.io.superVisual('explosion');self.io.log('plane super explosion')
        end
    end
    self.superContactLatched=i.superContact or false
    if self.superPulses>0 then
        self.superPulseTime=self.superPulseTime-dt
        if self.superPulseTime<=0 then
            self.io.emit(self.superPulses==4 and 9900620 or 9900622)
            self.superPulses=self.superPulses-1;self.superPulseTime=self.superPulseTime+.25
            if self.superPulses==0 then
                self.superRecovery=.25;self.io.superVisual('off');self.visualTime=0
                self.io.log('plane super ended')
            end
        end
    end
    local vertical=(i.up and 1 or 0)-(i.down and 1 or 0)
    if self.takeoff>0 then self.takeoff=self.takeoff-dt;vertical=1 end
    if self.landing then vertical=-1 end
    local moving=(i.move or 0)>.2
    local angle=i.angle or 0
    -- Original plane bomb remains steerable during the three-second countdown.
    -- Only intro/explosion are stationary; this also anchors all four hits.
    if self.superIntro>0 or self.superPulses>0 then moving=false;vertical=0 end
    if i.menu then moving=false;vertical=0 end
    local index=1
    if moving then
        local direction=math.floor((angle+22.5)/45)%8
        -- Keep a six-degree margin at sector borders. Lock-on camera/yaw noise
        -- must not repeatedly restart two neighbouring full-body gesture clips.
        if self.direction~=nil then
            local delta=(angle-self.direction*45+180)%360-180
            if math.abs(delta)<=28.5 then direction=self.direction end
        end
        self.direction=direction
        local block=vertical==1 and 1 or vertical==-1 and 2 or 0
        index=2+block*8+direction
    elseif vertical==1 then index=26;self.direction=nil
    elseif vertical==-1 then index=27;self.direction=nil
    else self.direction=nil end
    if self.gesture~=gestures[index] then
        self.gesture=gestures[index];self.io.motion(self.gesture);self.markerWait=.65
    end
    if i.ready then self.unconfirmed=0
    else self.unconfirmed=self.unconfirmed+dt end
    if self.unconfirmed>.8 then self:stop('flight animation not confirmed');return true end
    self.io.speed(self.mini and 720/520 or 1)
    local shooting=i.fire and not self.landing and not i.menu and not i.damaged and i.ready and self.super<=0 and self.superIntro<=0 and self.superPulses<=0 and self.superRecovery<=0 and self.exPending<=0 and self.bombWave==0
    if shooting and self.shot<=0 then
        self.io.emit(self.mini and 9900601 or (self.weapon==1 and 9900600 or 9900610))
        self.shot=self.shot+((self.mini or self.weapon==1) and .07 or .6)
    end
    if not shooting then self.shot=math.max(0,self.shot) end
    self.io.hud();return true
end
