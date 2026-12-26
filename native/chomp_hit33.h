// Called inside the native character-hit renderer, after damage application.
// A per-thread, stacked context keeps concurrent/reentrant attacks independent.
extern "C" {
WIN u32 __stdcall TlsAlloc();
WIN void* __stdcall TlsGetValue(u32);
WIN int __stdcall TlsSetValue(u32,void*);
}
typedef void (*Impact33)(void*,void*);
static Impact33 native_impact33=0;
static u32 tls33=0xffffffff;
static int impact_displacement33[3]={};
struct HitContext33 {void* bullet;void* target;int hp_before;u64 handle;int id;};
static u8 invoke_damage33(void* info,void* target,void* bullet,bool tracked,int before) {
    HitContext33 ctx={};Key32 key={};void* previous=0;bool pushed=false;
    if(tracked&&tls33!=0xffffffff&&key32(bullet,&key)) {
        ctx.bullet=bullet;ctx.target=target;ctx.hp_before=before;ctx.handle=key.handle;ctx.id=key.id;
        previous=TlsGetValue(tls33);pushed=TlsSetValue(tls33,&ctx)!=0;
    }
    u8 result=0;
    __try {result=native_damage32(info,target,bullet);}
    __finally {if(pushed)TlsSetValue(tls33,previous);}
    return result;
}
static void impact_hook33(void* bullet,void* hit_info) {
    Key32 key={};bool ours=enabled32&&key32(bullet,&key);
    if(!ours){native_impact33(bullet,hit_info);return;}
    HitContext33* ctx=tls33==0xffffffff?0:(HitContext33*)TlsGetValue(tls33);int after=0;
    if(ctx&&ctx->bullet==bullet&&ctx->handle==key.handle&&ctx->id==key.id&&
       hp32(ctx->target,&after)&&after<ctx->hp_before)native_impact33(bullet,hit_info);
}
static bool signatures33() {
    for(u32 i=0;i<3;++i)if(!bytes_equal(module_base+IMPACT_SITES33[i],IMPACT_CALLS33[i],5))return false;
    return bytes_equal(module_base+0x39d010,IMPACT_ENTRY33,sizeof(IMPACT_ENTRY33));
}
static bool install_impact33() {
    tls33=TlsAlloc();if(tls33==0xffffffff)return false;
    native_impact33=(Impact33)(module_base+0x39d010);
    u8* site=module_base+0x398d5a;u64 anchor=(u64)site&~65535ULL;u8* relay=0;
    for(u64 delta=65536;delta<0x70000000ULL&&!relay;delta+=65536) {
        relay=(u8*)VirtualAlloc((void*)(anchor+delta),4096,0x3000,4);
        if(!relay&&anchor>delta)relay=(u8*)VirtualAlloc((void*)(anchor-delta),4096,0x3000,4);
    }
    if(!relay)return false;
    relay[0]=0xff;relay[1]=0x25;*(u32*)(relay+2)=0;*(void**)(relay+6)=(void*)&impact_hook33;
    u32 old=0;if(!VirtualProtect(relay,4096,0x20,&old))return false;
    FlushInstructionCache(GetCurrentProcess(),relay,14);
    for(u32 i=0;i<3;++i) {
        site=module_base+IMPACT_SITES33[i];
        i64 relative=(i64)relay-(i64)(site+5);if(relative<-2147483648LL||relative>2147483647LL)return false;
        if(!VirtualProtect(site,5,0x40,&old))return false;
        *(volatile int*)(site+1)=(int)relative;impact_displacement33[i]=(int)relative;
        u32 ignored=0;VirtualProtect(site,5,old,&ignored);FlushInstructionCache(GetCurrentProcess(),site,5);
    }
    return true;
}
static bool impact_hook_intact33() {
    for(u32 i=0;i<3;++i)if(*(int*)(module_base+IMPACT_SITES33[i]+1)!=impact_displacement33[i])return false;
    return true;
}
extern "C" __declspec(dllexport) int CupheadTestInit33(Impact33 fn) {
    if(tls33==0xffffffff)tls33=TlsAlloc();native_impact33=fn;return tls33!=0xffffffff;
}
extern "C" __declspec(dllexport) void CupheadTestImpact33(void* bullet,void* hit_info) {impact_hook33(bullet,hit_info);}
extern "C" __declspec(dllexport) int CupheadTestContextEmpty33() {return tls33==0xffffffff||TlsGetValue(tls33)==0;}
