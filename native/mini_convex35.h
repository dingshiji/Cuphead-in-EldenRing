// Native convex sub-sweeps, captured before the engine queues its real contacts.
// A positive separating-plane certificate is required to discard a contact.
// This does not alter enemy attack shapes, character ragdolls, HP, or hit caches.
struct DVec35 {double x,y,z;};
static DVec35 sub35(DVec35 a,DVec35 b){DVec35 r={a.x-b.x,a.y-b.y,a.z-b.z};return r;}
static double dot35(DVec35 a,DVec35 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static DVec35 dv35(Vec34 a){DVec35 r={a.x,a.y,a.z};return r;}
static bool hull_miss35(const Vec34* points,u32 count,float radius,const Sweep34& target){
    if(!points||!count||count>512||!(radius>=0&&radius<=100)||!vector34(target.a)||!vector34(target.b)||
       !(target.radius>0&&target.radius<=10))return false;
    double magnitude=1;
    for(u32 i=0;i<count;++i){
        if(!vector34(points[i]))return false;
        const float* p=&points[i].x;
        for(u32 j=0;j<3;++j){double a=p[j]<0?-double(p[j]):p[j];if(a>magnitude)magnitude=a;}
    }
    // Native transforms are float32. This padding covers transform/storage
    // rounding, while all projection arithmetic below uses doubles.
    double r=double(radius)+target.radius+.001+magnitude*0.0000004;
    DVec35 ta=dv35(target.a),tb=dv35(target.b),v=sub35(dv35(points[0]),ta);
    for(u32 iteration=0;iteration<128;++iteration){
        double length=dot35(v,v);if(length<=r*r)return false;
        u32 index=0;double best=dot35(v,dv35(points[0]));
        for(u32 i=1;i<count;++i){double value=dot35(v,dv35(points[i]));if(value<best){best=value;index=i;}}
        DVec35 endpoint=dot35(v,ta)>dot35(v,tb)?ta:tb;
        DVec35 w=sub35(dv35(points[index]),endpoint);double projection=dot35(v,w);
        // Every point of the entire swept convex hull lies beyond this plane.
        if(projection>0&&projection*projection>r*r*length*(1.0+1e-12))return true;
        DVec35 direction=sub35(w,v);double den=dot35(direction,direction);
        if(den<=1e-24)return false;
        double t=clamp34(-dot35(v,direction)/den);if(t<=1e-14)return false;
        v.x+=t*direction.x;v.y+=t*direction.y;v.z+=t*direction.z;
    }
    return false; // No certificate means native behavior, never guessed immunity.
}
struct Hull35 {
    void* attack;void* shape;u64 owner;u64 stamp;u32 generation,count;
    bool complete,invalid,in_use;float radius;Vec34 points[512];
};
struct Capture35 {Hull35* hull;u32 generation;void* attack;};
static Hull35 hulls35[256];
static void* hull_lock35=0;
static u32 capture_tls35=0xffffffff;
typedef void (*Query35)(void*);
typedef void (*SubSweep35)(void*,const Vec34*,const Vec34*,const float*);
static Query35 native_query35=0;
static SubSweep35 native_subsweep35=0;
static int query_displacements35[2]={};
static u32 generation35=0;
static bool attack_key35(void* attack,void** shape,u64* owner){
    __try {
        if(!attack)return false;
        *shape=*(void**)((u8*)attack+8);*owner=*(u64*)((u8*)attack+0x30);
        if(!*shape)return false;
        void* vt=*(void**)*shape;
        return vt==module_base+0x2ef1db0||vt==module_base+0x2ef1ba0||
               vt==module_base+0x2ed1ff0||vt==module_base+0x2ef1888;
    }__except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static Hull35* begin_hull35(void* attack){
    Sweep34 target={};bool active=enabled32&&mini_player34(mini_player_hint35,&target);
    void* shape=0;u64 owner=0;bool supported=active&&attack_key35(attack,&shape,&owner);
    u64 now=GetTickCount64();Hull35* candidate=0;
    AcquireSRWLockExclusive(&hull_lock35);
    for(u32 i=0;i<256;++i){
        Hull35* h=hulls35+i;
        if(h->attack==attack){
            if(h->in_use){h->invalid=true;candidate=0;break;}
            candidate=h;break;
        }
        if(!h->in_use&&(!h->attack||now-h->stamp>1000))candidate=h;
    }
    if(candidate){
        candidate->complete=false;
        if(supported){
            candidate->attack=attack;candidate->shape=shape;candidate->owner=owner;
            candidate->stamp=now;candidate->generation=++generation35;candidate->count=0;
            candidate->invalid=false;candidate->in_use=true;candidate->radius=0;
        }else candidate=0;
    }
    ReleaseSRWLockExclusive(&hull_lock35);return candidate;
}
static bool append_hull35(Hull35* h,void* attack,const Vec34* from,const Vec34* to,const float* matrix){
    __try {
        void* shape=0;u64 owner=0;
        if(!attack_key35(attack,&shape,&owner)||shape!=h->shape||owner!=h->owner||!from||!to||!matrix)return false;
        if(!vector34(*from)||!vector34(*to))return false;
        for(u32 i=0;i<12;++i)if(!finite34(matrix[i])||matrix[i]<-100||matrix[i]>100)return false;
        u8* sh=(u8*)shape;void* vt=*(void**)sh;u32 count=0;const u8* vertices=0;
        float radius=*(float*)(sh+0x20);
        if(vt==module_base+0x2ef1ba0){
            count=2;vertices=sh+0x60;
            float capsule_radius=*(float*)(sh+0x6c)*1.007320523262024f;
            if(!(capsule_radius>=0&&capsule_radius<=100))return false;
            if(capsule_radius>radius)radius=capsule_radius;
        }else{
            count=*(unsigned short*)(sh+0x3a);u32 offset=*(unsigned short*)(sh+0x3c);
            if(offset<6||offset>4096)return false;vertices=sh+0x3a+offset;
        }
        if(!count||count>64||!(radius>=0&&radius<=100)||h->count+count*2>512)return false;
        for(u32 i=0;i<count;++i){
            Vec34 local=*(Vec34*)(vertices+i*16);if(!vector34(local))return false;
            Vec34 p={matrix[0]*local.x+matrix[4]*local.y+matrix[8]*local.z,
                     matrix[1]*local.x+matrix[5]*local.y+matrix[9]*local.z,
                     matrix[2]*local.x+matrix[6]*local.y+matrix[10]*local.z};
            Vec34 a={p.x+from->x,p.y+from->y,p.z+from->z},b={p.x+to->x,p.y+to->y,p.z+to->z};
            if(!vector34(a)||!vector34(b))return false;
            h->points[h->count++]=a;h->points[h->count++]=b;
        }
        if(radius>h->radius)h->radius=radius;return true;
    }__except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static void subsweep_hook35(void* attack,const Vec34* from,const Vec34* to,const float* matrix){
    Capture35* capture=capture_tls35==0xffffffff?0:(Capture35*)TlsGetValue(capture_tls35);
    if(enabled32&&capture&&capture->hull&&capture->attack==attack){
        AcquireSRWLockExclusive(&hull_lock35);
        Hull35* h=capture->hull;
        if(h->generation==capture->generation&&h->in_use&&!h->invalid){
            if(!append_hull35(h,attack,from,to,matrix))h->invalid=true;
        }
        ReleaseSRWLockExclusive(&hull_lock35);
    }
    native_subsweep35(attack,from,to,matrix);
}
static void query_hook35(void* attack){
    Hull35* h=begin_hull35(attack);Capture35 capture={h,h?h->generation:0,attack};
    void* previous=capture_tls35==0xffffffff?0:TlsGetValue(capture_tls35);
    bool pushed=capture_tls35!=0xffffffff&&TlsSetValue(capture_tls35,&capture)!=0;
    bool returned=false;
    __try {native_query35(attack);returned=true;}
    __finally {
        if(pushed)TlsSetValue(capture_tls35,previous);
        if(h){
            AcquireSRWLockExclusive(&hull_lock35);
            if(h->generation==capture.generation){h->complete=returned&&pushed&&!h->invalid&&h->count>0;h->in_use=false;}
            ReleaseSRWLockExclusive(&hull_lock35);
        }
    }
}
static bool evaluate_contacts35(void* attack,Hull35* h,u8** begin_out,u32* count_out,bool* drop,u32* removed){
    __try {
        u8* begin=*(u8**)((u8*)attack+0x238);u8* end=*(u8**)((u8*)attack+0x240);
        u64 first=(u64)begin,last=(u64)end;
        if(!begin||last<first||(last-first)%64||(last-first)/64>1024)return false;
        u32 count=(u32)((last-first)/64);*removed=0;
        for(u32 i=0;i<count;++i){
            Sweep34 mini={};drop[i]=false;
            if(mini_player34(*(void**)(begin+i*64+0x28),&mini)){
                _InterlockedIncrement(&mini_checked34);
                drop[i]=hull_miss35(h->points,h->count,h->radius,mini);if(drop[i])++*removed;
            }
        }
        *begin_out=begin;*count_out=count;return true;
    }__except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static bool prune_hull35(void* attack){
    if(!enabled32)return false;
    void* shape=0;u64 owner=0;if(!attack_key35(attack,&shape,&owner))return false;
    bool drop[1024];u8* begin=0;u32 count=0,removed=0;bool handled=false;u64 now=GetTickCount64();
    AcquireSRWLockExclusive(&hull_lock35);
    for(u32 i=0;i<256;++i){
        Hull35* h=hulls35+i;
        if(h->attack!=attack)continue;
        if(h->complete&&!h->in_use&&!h->invalid&&h->shape==shape&&h->owner==owner&&now-h->stamp<1000)
            handled=evaluate_contacts35(attack,h,&begin,&count,drop,&removed);
        h->complete=false;break;
    }
    ReleaseSRWLockExclusive(&hull_lock35);
    if(!handled)return false;
    u32 write=0;
    for(u32 read=0;read<count;++read)if(!drop[read]){
        if(write!=read)memcpy(begin+write*64,begin+read*64,64);++write;
    }
    if(removed){*(u8**)((u8*)attack+0x240)=begin+write*64;for(u32 i=0;i<removed;++i)_InterlockedIncrement(&mini_missed34);}
    return true;
}
static bool signatures35(){
    for(u32 i=0;i<2;++i)if(!bytes_equal(module_base+CAPTURE_SITES35[i],CAPTURE_CALLS35[i],5))return false;
    return bytes_equal(module_base+0x523780,QUERY_ENTRY35,sizeof(QUERY_ENTRY35))&&
        bytes_equal(module_base+0x524340,SUBSWEEP_ENTRY35,sizeof(SUBSWEEP_ENTRY35))&&
        bytes_equal(module_base+0x1881c40,CAPSULE_LAYOUT35,sizeof(CAPSULE_LAYOUT35));
}
static bool install_capture35(){
    capture_tls35=TlsAlloc();if(capture_tls35==0xffffffff)return false;
    native_query35=(Query35)(module_base+0x523780);native_subsweep35=(SubSweep35)(module_base+0x524340);
    u64 anchor=(u64)(module_base+0x529024)&~65535ULL;u8* relay=0;
    for(u64 delta=65536;delta<0x70000000ULL&&!relay;delta+=65536){
        relay=(u8*)VirtualAlloc((void*)(anchor+delta),4096,0x3000,4);
        if(!relay&&anchor>delta)relay=(u8*)VirtualAlloc((void*)(anchor-delta),4096,0x3000,4);
    }
    if(!relay)return false;
    void* hooks[2]={(void*)&query_hook35,(void*)&subsweep_hook35};
    for(u32 i=0;i<2;++i){u8* r=relay+i*16;r[0]=0xff;r[1]=0x25;*(u32*)(r+2)=0;*(void**)(r+6)=hooks[i];}
    u32 old=0;if(!VirtualProtect(relay,4096,0x20,&old)){VirtualFree(relay,0,0x8000);return false;}
    FlushInstructionCache(GetCurrentProcess(),relay,32);
    for(u32 i=0;i<2;++i){
        u8* site=module_base+CAPTURE_SITES35[i];i64 rel=(i64)(relay+i*16)-(i64)(site+5);
        if(rel<-2147483648LL||rel>2147483647LL||!VirtualProtect(site,5,0x40,&old))return false;
        *(volatile int*)(site+1)=(int)rel;query_displacements35[i]=(int)rel;
        u32 ignored=0;VirtualProtect(site,5,old,&ignored);FlushInstructionCache(GetCurrentProcess(),site,5);
    }
    return true;
}
static bool capture_intact35(){for(u32 i=0;i<2;++i)if(*(int*)(module_base+CAPTURE_SITES35[i]+1)!=query_displacements35[i])return false;return true;}
extern "C" __declspec(dllexport) int CupheadTestHull35(const Vec34* p,u32 n,float radius,const Sweep34* target){return hull_miss35(p,n,radius,*target);}
extern "C" __declspec(dllexport) int CupheadTestInit35(void* player,Query35 query,SubSweep35 subsweep){
    if(capture_tls35==0xffffffff)capture_tls35=TlsAlloc();
    mini_player_hint35=player;native_query35=query;native_subsweep35=subsweep;
    memset(hulls35,0,sizeof(hulls35));return capture_tls35!=0xffffffff;
}
extern "C" __declspec(dllexport) void CupheadTestQuery35(void* attack){query_hook35(attack);}
extern "C" __declspec(dllexport) void CupheadTestSubSweep35(void* attack,const Vec34* a,const Vec34* b,const float* matrix){subsweep_hook35(attack,a,b,matrix);}
extern "C" __declspec(dllexport) int CupheadTestPrune35(void* attack){return prune_hull35(attack);}
extern "C" __declspec(dllexport) int CupheadTestCaptureEmpty35(){return capture_tls35==0xffffffff||TlsGetValue(capture_tls35)==0;}
