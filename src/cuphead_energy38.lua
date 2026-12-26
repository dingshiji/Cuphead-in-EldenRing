-- Cumulative native hit receipts. File reads may be delayed or unavailable; a
-- later snapshot includes all intervening hits and is consumed exactly once.
CupheadEnergy38={}
function CupheadEnergy38.new(read)
    local s={read=read,timer=0,native=false,session=nil,owner=nil,total=0,discard=false}
    function s:step(dt,active)
        if not active then self.discard=true end
        self.timer=self.timer-dt
        if self.timer>0 then return 0,self.native end
        self.timer=.05
        local text=self.read()
        if type(text)~='string' then return 0,self.native end
        local session,owner,digits=string.match(text,'^EN38 ([%da-f]+) ([%da-f]+) (%d+)\n$')
        if not session or #session~=16 or #owner~=16 or #digits>16 then return 0,self.native end
        local total=tonumber(digits)
        if not total or total<0 or total>9007199254740991 or total~=math.floor(total) then return 0,self.native end
        local delta=0
        if self.session==session and total>=self.total then
            if self.owner==owner then delta=total-self.total
            elseif self.owner=='0000000000000000' then delta=total end
        end
        -- A new native session, different character, or decreasing counter is
        -- a new baseline, never a source of energy from a previous playthrough.
        if self.discard or not active then delta=0 end
        self.session=session;self.owner=owner;self.total=total
        self.discard=false;self.native=true
        return delta,true
    end
    return s
end
