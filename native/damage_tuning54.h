// Saved settings arrive as native, expiring SpEffects from common EMEVD.
// Called on the native player physics update thread, not the audio worker.
// Only newly-created FinalDamageRate rows are written; no saves, enemy HP,
// attack power, progression effects, projectile state or base-game rows change.
#include "tuning54_build.h"
#ifdef EXPONENTIAL_TUNING67
#define TUNING_MAX_CODE54 31
#define TUNING_MIN_BOUND54 .196f
#define TUNING_MAX_BOUND54 11.40f
static float factor54(u32 n) {
    static const float powers[]={.1975308642f,.2962962963f,.4444444444f,.6666666667f,1.f,1.5f,2.25f,3.375f,5.0625f,7.59375f,11.390625f};
    return n>=21&&n<=31?powers[n-21]:n*.25f;
}
#else
#define TUNING_MAX_CODE54 20
#define TUNING_MIN_BOUND54 .24f
#define TUNING_MAX_BOUND54 5.01f
static float factor54(u32 n) { return n*.25f; }
#endif
struct MemoryInfo54 { void* base; void* allocation; u32 allocationProtect; u32 pad; u64 size; u32 state,protect,type,pad2; };
extern "C" WIN u64 __stdcall VirtualQuery(const void*,MemoryInfo54*,u64);
extern "C" WIN u64 __stdcall GetTickCount64();
static bool memory54(const void* address,u64 size,bool write=false) {
    u64 p=(u64)address;if(p<0x10000||p>0x7fffffffffffULL||size>0x100000)return false;
    MemoryInfo54 m={};if(VirtualQuery(address,&m,sizeof(m))!=sizeof(m))return false;
    if(m.state!=0x1000||(m.protect&0x101)||p+size<p||p+size>(u64)m.base+m.size)return false;
    u32 perm=m.protect&255;
    return write?(perm==4||perm==8): (perm==2||perm==4||perm==8||perm==0x20||perm==0x40||perm==0x80);
}
static u8* pointer54(const void* where) {
    if(!memory54(where,8))return 0;u8* p=*(u8* const*)where;
    return ((u64)p&7)||!memory54(p,8)?0:p;
}
static int settings54(void* owner,unsigned int* values) {
    for(u32 i=0;i<TUNING_COUNT54;++i)values[i]=4;
    if(!memory54(owner,0x180))return 0;
    u8* effect=pointer54((u8*)owner+0x178);if(!effect)return 0;
    u8* node=pointer54(effect+8);bool mode=false;unsigned int counts[TUNING_COUNT54]={};
    for(u32 j=0;node&&j<512;++j) {
        if(!memory54(node,0x38))return 0;int id=*(int*)(node+8);
        if(id==9900000)mode=true;
        if(id>=9930000&&id<9930000+TUNING_COUNT54*32) {
            u32 cat=(id-9930000)/32,step=(id-9930000)%32;
            if(step>=1&&step<=TUNING_MAX_CODE54&&step!=4){values[cat]=step;++counts[cat];}
        }
        u8* next=pointer54(node+0x30);if(next==node)return 0;node=next;
    }
    if(node||!mode)return 0;
    // Old markers expire in 0.5 s. During a menu change, don't choose an
    // arbitrary one if both old and new are present. The menu waits 0.8 s.
    for(u32 i=0;i<TUNING_COUNT54;++i)if(counts[i]>1)values[i]=0;
    return 1;
}
static int apply_rates54(u8* data,u64 size,const unsigned int* values) {
    if(size<TUNING_SIZE54||size>TUNING_SIZE54+65536||!memory54(data,TUNING_SIZE54,true))return -1;
    static const char expected[]="FINAL_DAMAGE_RATE_PARAM_ST";
    if(!bytes_equal(data+TUNING_TYPE_OFFSET54,(const u8*)expected,sizeof(expected)))return -2;
    for(u32 i=0;i<TUNING_COUNT54;++i)if(values[i]>TUNING_MAX_CODE54)return -3;
    // Validate every descriptor and every row BEFORE changing any of them.
    for(u32 i=0;i<TUNING_ROWS54;++i) {
        const TuningRow54& r=TUNING_ROWS_DATA54[i];
        if(*(u32*)(data+r.descriptor)!=r.id||*(u64*)(data+r.descriptor+8)!=r.data)return -4;
        const float* f=(const float*)(data+r.data);
        for(u32 k=0;k<5;++k)if(!(f[k]>=r.base[k]*TUNING_MIN_BOUND54&&f[k]<=r.base[k]*TUNING_MAX_BOUND54))return -5;
        if(f[5]!=r.base[5]||f[6]!=r.base[6])return -6;
    }
    int changes=0;
    for(u32 i=0;i<TUNING_ROWS54;++i) {
        const TuningRow54& r=TUNING_ROWS_DATA54[i];u32 n=values[r.category];if(!n)continue;
        float factor=factor54(n);float* f=(float*)(data+r.data);
        for(u32 k=0;k<5;++k){float v=r.base[k]*factor;if(f[k]!=v){f[k]=v;++changes;}}
    }
    return changes;
}
static int resolve_apply54(void* owner) {
    unsigned int values[TUNING_COUNT54];if(!settings54(owner,values))return 0;
    // 1.17.1 singleton: constructor call at 0xd237d8 followed by this store.
    // Build checks its bytes plus the RTTI-resolved repository vtable.
    u8* repo=pointer54(module_base+0x3d88f78);
    if(!repo||*(void**)repo!=module_base+0x2bba778)return -10;
    const u32 holder=0x80+184*0x48;
    if(!memory54(repo+holder,0x10)||*(u32*)(repo+holder)<1||*(u32*)(repo+holder)>8)return -11;
    u8* cap=pointer54(repo+holder+8);if(!cap)return -12;
    u8* resource=pointer54(cap+0x80);if(!resource||!memory54(resource+0x78,0x10))return -13;
    u64 size=*(u64*)(resource+0x78);u8* data=pointer54(resource+0x80);if(!data)return -14;
    int result=apply_rates54(data,size,values);return result<0?result:result+1;
}
static void tuning_tick54(void* owner) {
    static u64 next=0;static int last=-99;static bool enabled=false;
    if(!tuning_runtime54)return;
    u64 now=GetTickCount64();if(now<next)return;next=now+100;
    if(!enabled) {
        if(!bytes_equal(module_base+0xd237d8,TUNING_REPO_SIG54,sizeof(TUNING_REPO_SIG54)))return;
        enabled=true;
    }
    int status=0;
    __try{status=resolve_apply54(owner);}__except(1){status=-100;}
    if(status>1)log("TUNING54: independent damage multipliers applied; progression preserved.\r\n");
    if(status==1&&last!=1&&last<=0)log("TUNING54: loaded mod damage rows validated; saved settings synchronized.\r\n");
    if(status<0&&status!=last) {
        const char hex[]="0123456789ABCDEF";char msg[]="TUNING54: validation refused code 00; no further writes.\r\n";
        u32 n=(u32)-status;msg[33]=hex[(n>>4)&15];msg[34]=hex[n&15];log(msg);
    }
    last=status;
}
extern "C" __declspec(dllexport) int CupheadTestTuning54(void* data,u64 size,const unsigned int* values) {
    __try{return apply_rates54((u8*)data,size,values);}__except(1){return -100;}
}
extern "C" __declspec(dllexport) int CupheadTestTuningSettings54(void* owner,unsigned int* values) {
    __try{return settings54(owner,values);}__except(1){return -100;}
}
extern "C" __declspec(dllexport) int CupheadTestTuningResolve54(void* base,void* owner) {
    u8* previous=module_base;module_base=(u8*)base;int result=-100;
    __try{result=resolve_apply54(owner);}__except(1){result=-100;}
    module_base=previous;return result;
}
