// The native type-5 absorption path skips hit/death processing, including its FX.
// Keep that no-child removal path, but emit only the configured force-erase FX.
#include "parry40_ids.h"
typedef u8 (*ParryFilter40)(void*,u8,u8);
typedef u64 (*ParryRemove40)(void*,void*);
typedef void (*ParryFx40)(void*,void*);
static ParryFilter40 native_parry_filter40=0;
static ParryRemove40 native_parry_remove40=0;
static ParryFx40 native_parry_fx40=0;
static int parry_displacement40[2]={};
static volatile long parry_bursts40=0,parry_filtered40=0;
struct ParryKey40 {u64 handle,owner;int id;const u8* row;};
static bool pink_id40(int id) {
    u32 lo=0,hi=sizeof(PINK_IDS40)/sizeof(PINK_IDS40[0]);
    while(lo<hi){u32 m=lo+(hi-lo)/2;if(PINK_IDS40[m]<id)lo=m+1;else hi=m;}
    return lo<sizeof(PINK_IDS40)/sizeof(PINK_IDS40[0])&&PINK_IDS40[lo]==id;
}
static bool parry_key40(void* bullet,ParryKey40* key) {
    __try {
        if(!bullet||*(void**)bullet!=module_base+0x2a2aed0)return false;
        const u8* b=(const u8*)bullet;
        int index=*(const int*)(b+0x4a0);const int* states=*(const int**)(b+0x498);
        if(!states||index<0||index>4)return false;
        int phase=states[index];if(phase<1||phase>3)return false;
        const u8* state=b+(phase==1?0xd90:phase==2?0xdc0:0xdf0);
        key->row=*(const u8**)(state+8);key->id=*(const int*)(state+16);
        key->handle=*(const u64*)(b+8);key->owner=*(const u64*)(b+0x4c0);
        return key->row&&(u32)key->handle!=0xffffffffU&&(u32)key->owner!=0xffffffffU;
    } __except(1) {return false;}
}
static bool parry_source40(void* source,ParryKey40* key) {
    if(!resolve32||!parry_key40(source,key)||key->id!=99009200)return false;
    __try {if(key->row[0xd7]!=5)return false;} __except(1) {return false;}
    void* owner=resolve32(key->owner);int hp=0;
    return owner&&player_mode32(source)&&hp32(owner,&hp)&&hp>0;
}
static bool parry_target40(void* target,const ParryKey40& source,ParryKey40* key) {
    if(!parry_key40(target,key)||!pink_id40(key->id)||key->handle==source.handle||key->owner==source.owner)return false;
    __try {return (key->row[0x9b]&0x20)!=0&&*(const int*)(key->row+0xf4)==492042;}
    __except(1) {return false;}
}
static u8 parry_filter_hook40(void* target,u8 type,u8 same_owner,void* source) {
    ParryKey40 sk={},tk={};
    if(enabled32&&type==5&&parry_source40(source,&sk)&&
       (same_owner||!parry_target40(target,sk,&tk))) {
        _InterlockedIncrement(&parry_filtered40);return 0;
    }
    return native_parry_filter40(target,type,same_owner);
}
static bool parry_info40(void* info,const ParryKey40& source) {
    __try {
        const u8* p=(const u8*)info;
        return p&&(p[0x40]&0x10)!=0&&*(const u64*)(p+0x20)==source.handle;
    } __except(1) {return false;}
}
static u64 parry_remove_hook40(void* manager,void* target,void* source,void* info) {
    ParryKey40 sk={},tk={};
    if(enabled32&&native_parry_fx40&&parry_source40(source,&sk)&&
       parry_target40(target,sk,&tk)&&parry_info40(info,sk)) {
        // 0x39ca60 only emits sfxId_ForceErase at the native contact transform.
        // Do NOT call 0x399140: its hit handler can spawn damaging child bullets.
        native_parry_fx40(target,info);_InterlockedIncrement(&parry_bursts40);
    }
    return native_parry_remove40(manager,target);
}
static bool parry_signatures40() {
    for(u32 i=0;i<sizeof(PARRY_SIGNATURES40)/sizeof(PARRY_SIGNATURES40[0]);++i)
        if(!bytes_equal(module_base+PARRY_SIGNATURES40[i].rva,PARRY_SIGNATURES40[i].bytes,PARRY_SIGNATURES40[i].size))return false;
    return true;
}
static u32 parry_relay40(u8* out,bool remove) {
    // At both call sites RSI is the resolved absorber. RBP-0x80 contains the
    // fully initialized native erasure contact for the removal call only.
    u32 n=0;out[n++]=0x49;out[n++]=0x89;out[n++]=remove?0xf0:0xf1;
    if(remove){out[n++]=0x4c;out[n++]=0x8d;out[n++]=0x4d;out[n++]=0x80;}
    out[n++]=0xff;out[n++]=0x25;*(u32*)(out+n)=0;n+=4;
    *(void**)(out+n)=remove?(void*)&parry_remove_hook40:(void*)&parry_filter_hook40;n+=8;
    return n;
}
static bool install_parry40() {
    const u32 sites[2]={0x3a9485,0x3a9720};u8* relay=0;
    u64 anchor=(u64)(module_base+sites[0])&~65535ULL;
    for(u64 d=65536;d<0x70000000ULL&&!relay;d+=65536){
        relay=(u8*)VirtualAlloc((void*)(anchor+d),4096,0x3000,4);
        if(!relay&&anchor>d)relay=(u8*)VirtualAlloc((void*)(anchor-d),4096,0x3000,4);
    }
    if(!relay)return false;
    parry_relay40(relay,false);parry_relay40(relay+32,true);
    for(u32 i=0;i<2;++i){
        i64 rel=(i64)(relay+i*32)-(i64)(module_base+sites[i]+5);
        if(rel<-2147483648LL||rel>2147483647LL){VirtualFree(relay,0,0x8000);return false;}
        parry_displacement40[i]=(int)rel;
    }
    u32 old=0;if(!VirtualProtect(relay,4096,0x20,&old)){VirtualFree(relay,0,0x8000);return false;}
    FlushInstructionCache(GetCurrentProcess(),relay,64);
    native_parry_filter40=(ParryFilter40)(module_base+0x398880);
    native_parry_remove40=(ParryRemove40)(module_base+0x3a7020);
    native_parry_fx40=(ParryFx40)(module_base+0x39ca60);
    u8* first=module_base+sites[0];u32 span=sites[1]+5-sites[0];
    if(!VirtualProtect(first,span,0x40,&old))return false;
    for(u32 i=0;i<2;++i)*(volatile int*)(module_base+sites[i]+1)=parry_displacement40[i];
    u32 ignored=0;VirtualProtect(first,span,old,&ignored);FlushInstructionCache(GetCurrentProcess(),first,span);
    return true;
}
static bool parry_intact40() {
    const u32 sites[2]={0x3a9485,0x3a9720};
    for(u32 i=0;i<2;++i)if(module_base[sites[i]]!=0xe8||*(int*)(module_base+sites[i]+1)!=parry_displacement40[i])return false;
    return true;
}
extern "C" __declspec(dllexport) void CupheadTestInitParry40(ParryFilter40 filter,ParryRemove40 remove,ParryFx40 fx,Resolve32 resolver) {
    native_parry_filter40=filter;native_parry_remove40=remove;native_parry_fx40=fx;resolve32=resolver;
    parry_bursts40=0;parry_filtered40=0;
}
extern "C" __declspec(dllexport) int CupheadTestPinkId40(int id){return pink_id40(id);}
extern "C" __declspec(dllexport) u8 CupheadTestParryFilter40(void* target,u8 type,u8 same,void* source){return parry_filter_hook40(target,type,same,source);}
extern "C" __declspec(dllexport) u64 CupheadTestParryRemove40(void* mgr,void* target,void* source,void* info){return parry_remove_hook40(mgr,target,source,info);}
extern "C" __declspec(dllexport) u32 CupheadTestParryRelay40(u8* out,int remove){return parry_relay40(out,remove!=0);}
extern "C" __declspec(dllexport) void CupheadTestEnableParry40(int enabled){enabled32=enabled;}
