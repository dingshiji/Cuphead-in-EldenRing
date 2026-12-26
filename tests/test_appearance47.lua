local count=0
local content='AP47 2 2 2 2'
io={open=function()return {read=function()return content end,close=function()end}end}
local function adapter(actor)
    local active={};local adds=0
    local s=CupheadAppearance47.new({add=function(id)active[id]=true;adds=adds+1 end,clear=function(id)active[id]=nil end},actor)
    local function tick(enabled) s:step(.2,enabled) end
    local function check(id)
        local n=0;for k in pairs(active)do assert(k==id,'cross-target preset');n=n+1 end
        assert(n==(id==-1 and 0 or 1),'exactly one or no appearance effect');count=count+1
    end
    return s,tick,check
end
local player,pt,pc=adapter('player')
local horse,ht,hc=adapter('horse')
pt(true);ht(true);pc(-1);hc(-1)
for b=0,6 do for c=0,4 do
    content='AP47 '..b..' '..c..' 2 2';pt(true);ht(true)
    pc(b==2 and c==2 and -1 or 9906000+b*5+c);hc(-1)
    content='AP47 2 2 '..b..' '..c;pt(true);ht(true)
    pc(-1);hc(b==2 and c==2 and -1 or 9906000+b*5+c)
end end
for _,bad in ipairs({'','AP47 99 99 99 99','AP47 -1 2 2 2','AP47 3','partially written','AP47 3 3 2 2 garbage'})do
    content=bad;pt(true);ht(true);pc(-1);hc(-1)
end
content='AP47 6 4 6 4';pt(true);ht(true);pc(9906034);hc(9906034)
pt(false);ht(false);pc(-1);hc(-1)
content='AP47 2 2 2 2';pt(true);ht(true);pc(-1);hc(-1)
return count
