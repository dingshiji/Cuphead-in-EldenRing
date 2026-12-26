local checks=0
local function check(v,m) assert(v,m);checks=checks+1 end
local function packet(total,session,owner)
 return 'EN38 '..(session or '0000000000000001')..' '..(owner or '0000000000000002')..' '..tostring(total)..'\n'
end
local current=nil
local function reader() return current end
for _,fps in ipairs({30,60,120}) do
 local c=CupheadEnergy38.new(reader);local sum=0;local oldTotal=0
 current='pending\n';local n,native=c:step(1/fps,true)
 check(n==0 and not native,'unavailable helper retains legacy source')
 current=packet(0,nil,'0000000000000000')
 for i=1,math.ceil(.1*fps) do n,native=c:step(1/fps,true);sum=sum+n end
 check(native and sum==0,'zero startup counter selects native without phantom energy')
 for frame=1,5*fps do
  oldTotal=oldTotal+40;current=packet(oldTotal)
  n,native=c:step(1/fps,true);sum=sum+n
 end
 for i=1,math.ceil(.1*fps) do n,native=c:step(1/fps,true);sum=sum+n end
 check(sum==5*fps*40,'continuous hits accounted once at '..fps..' fps')
 current=nil
 for i=1,fps do n,native=c:step(1/fps,true);check(n==0 and native,'read failure never mixes legacy FP') end
 current=packet(oldTotal+460);sum=0
 for i=1,math.ceil(.1*fps) do n,native=c:step(1/fps,true);sum=sum+n end
 check(sum==460,'later snapshot catches up once after failed reads')
 current=packet(oldTotal+500);sum=0
 for i=1,math.ceil(.1*fps) do n=c:step(1/fps,false);sum=sum+n end
 check(sum==0,'death does not gain energy')
 for i=1,math.ceil(.1*fps) do n=c:step(1/fps,true);sum=sum+n end
 check(sum==0,'respawn does not replay old hits')
 current=packet(1000,'0000000000000003');sum=0
 for i=1,math.ceil(.1*fps) do n=c:step(1/fps,true);sum=sum+n end
 check(sum==0,'new process/session baselines existing hits')
 current=packet(400,'0000000000000003','0000000000000004');sum=0
 for i=1,math.ceil(.1*fps) do n=c:step(1/fps,true);sum=sum+n end
 check(sum==0,'another character cannot inherit energy')
 current=packet(440,'0000000000000003','0000000000000004');sum=0
 for i=1,math.ceil(.1*fps) do n=c:step(1/fps,true);sum=sum+n end
 check(sum==40,'new character gains only subsequent hits')
end
local c=CupheadEnergy38.new(reader);current=packet(0);c:step(.1,true)
for _,bad in ipairs({'','EN38','EN38 1 2 40\n',packet(40)..'extra',packet(40):sub(1,-2),
 'EN38 0000000000000001 0000000000000002 -40\n','EN38 0000000000000001 0000000000000002 9007199254740992\n',
 'EN38 0000000000000001 0000000000000002 40.5\n'}) do
 current=bad;local n,mode=c:step(.1,true);check(n==0 and mode,'malformed snapshot cannot grant energy or revert source')
end
current=packet(40);check(c:step(.1,true)==40,'bad reads do not advance the valid baseline')
check(c:step(.1,true)==0,'repeated snapshot cannot grant twice')
current=packet(2);check(c:step(.1,true)==0,'decreasing counter is a new baseline')
current=packet(42);check(c:step(.1,true)==40,'counter recovery grants only its delta')
-- Reproduce old ready/clear handshake losing a hit arriving before a zero sample.
local fpReady=true;local legacy=0
for _,fp in ipairs({40,40,80,120,160}) do
 if fp<=0 then fpReady=true elseif fpReady then legacy=legacy+fp;fpReady=false end
end
check(legacy==40,'old FP handshake stops acknowledging a nonzero stream')
print('ENERGY_READER38_OK '..checks)
return checks
