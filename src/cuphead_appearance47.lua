-- Conservative object-local grading. Colour strength is a contrast/specular
-- approximation, NOT a luminance-preserving HSV saturation transform.
CupheadAppearance47={}
function CupheadAppearance47.new(api,actor)
    local s={api=api,actor=actor,timer=0,current=nil}
    function s:step(dt,enabled)
        self.timer=self.timer-dt
        if self.timer>0 then return end
        self.timer=.12
        local b,c=2,2
        if enabled and type(io)=='table' and type(io.open)=='function' then
            pcall(function()
                local f=io.open('@ROOT@/reports/appearance47.txt','r')
                if not f then return end
                local text=f:read('*a');f:close()
                local pb,pc,hb,hc=string.match(text,'^AP47 (%d+) (%d+) (%d+) (%d+)%s*$')
                local x,y=tonumber(self.actor=='horse' and hb or pb),tonumber(self.actor=='horse' and hc or pc)
                if x and y and x>=0 and x<=6 and y>=0 and y<=4 then b=x;c=y end
            end)
        end
        local selected=enabled and not (b==2 and c==2) and 9906000+b*5+c or -1
        if selected~=self.current then
            for id=9906000,9906034 do self.api.clear(id) end
            self.current=selected
            if self.api.log then self.api.log('appearance '..self.actor..' brightness='..b..' colour='..c) end
        end
        if selected~=-1 then self.api.add(selected) end
    end
    return s
end
