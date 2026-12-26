// Offline campaign helper. Engine sites are pinned to the inspected 2.7.1.0 PE
// (the game presents this build as 1.17.1). No save or parameter file access.
// This first implementation only corrects the two native physics capsule widths.
// Damage/ragdoll hitboxes are a separate, still unverified path.
typedef unsigned char u8;
typedef unsigned int u32;
typedef unsigned long long u64;
typedef long long i64;
typedef void* HANDLE;
#define WIN __declspec(dllimport)
extern "C" {
WIN void* __stdcall GetModuleHandleW(const wchar_t*);
WIN int __stdcall DisableThreadLibraryCalls(void*);
WIN void* __stdcall VirtualAlloc(void*,u64,u32,u32);
WIN int __stdcall VirtualFree(void*,u64,u32);
WIN int __stdcall VirtualProtect(void*,u64,u32,u32*);
WIN int __stdcall FlushInstructionCache(HANDLE,const void*,u64);
WIN HANDLE __stdcall GetCurrentProcess();
WIN HANDLE __stdcall CreateThread(void*,u64,u32(__stdcall*)(void*),void*,u32,u32*);
WIN int __stdcall CloseHandle(HANDLE);
WIN u32 __stdcall GetModuleFileNameW(void*,wchar_t*,u32);
WIN HANDLE __stdcall CreateFileW(const wchar_t*,u32,u32,void*,u32,u32,HANDLE);
WIN int __stdcall WriteFile(HANDLE,const void*,u32,u32*,void*);
WIN void __stdcall Sleep(u32);
int _fltused=0;
void* __cdecl memcpy(void*,const void*,u64);
void* __cdecl memset(void*,int,u64);
}
#pragma function(memcpy,memset)
extern "C" void* __cdecl memcpy(void* dst,const void* src,u64 n) {
    volatile u8* d=(volatile u8*)dst;const volatile u8* s=(const volatile u8*)src;
    for(u64 i=0;i<n;++i)d[i]=s[i];return dst;
}
extern "C" void* __cdecl memset(void* dst,int value,u64 n) {
    volatile u8* d=(volatile u8*)dst;for(u64 i=0;i<n;++i)d[i]=(u8)value;return dst;
}
#include "runtime31_build.h"
static u8* module_base=0;
static void* own_module=0;
#ifdef MINI_CONTACTS35
static void* volatile mini_player_hint35=0;
#endif
static volatile u32 shrinks=0;
static volatile u32 normal_calls=0;
static volatile u32 guarded_faults=0;
static volatile u32 invalid_sizes=0;
static int installed_displacement=0;
struct Capsule { float height,radius; u32 unknown; u8 flags; u8 padding[3]; };
static_assert(sizeof(Capsule)==16,"engine capsule descriptor size");
typedef void (*UpdateCapsules)(void*,const Capsule*,const Capsule*);
static UpdateCapsules update_capsules=0;
static bool finite_positive(float x) { return x>0.0001f && x<100.0f; }
static bool scaled_capsules(const Capsule* a,const Capsule* b,bool mini,Capsule* oa,Capsule* ob) {
    if(!mini)return false;
    if(!finite_positive(a->height)||!finite_positive(a->radius)||
       !finite_positive(b->height)||!finite_positive(b->radius))return false;
    *oa=*a;*ob=*b;
    // Heights already contain chrProxyHeightRate from the native caller.
    oa->radius*=0.6f;ob->radius*=0.6f;
    return true;
}
static bool has_effects(void* owner) {
    const u8* effect=*(const u8**)((u8*)owner+0x178);
    if(!effect)return false;
    const u8* node=*(const u8**)(effect+8);
    bool mode=false,mini=false;
    for(u32 i=0;node&&i<512;++i) {
        int id=*(const int*)(node+8);
        if(id==9900000)mode=true;
        if(id==9900502)mini=true;
        if(mode&&mini)return true;
        const u8* next=*(const u8**)(node+0x30);
        if(next==node)break;
        node=next;
    }
    return false;
}
#ifdef DAMAGE_TUNING54
static bool tuning_runtime54=false;
static void tuning_tick54(void* owner);
#endif
#ifdef CARD_GAUGE59
static bool gauge_runtime59=false;
static void gauge_tick59(void* owner);
#endif
static bool should_scale(void* physics) {
    void* owner=*(void**)((u8*)physics+8);
    if(!owner || *(void**)owner!=module_base+0x2a81cb0)return false;
    // Validate that this module belongs to the player, not a stale/shared proxy.
    const u8* modules=*(const u8**)((u8*)owner+0x190);
    if(!modules || *(void**)(modules+0x68)!=physics)return false;
#ifdef DAMAGE_TUNING54
    tuning_tick54(owner);
#endif
#ifdef CARD_GAUGE59
    gauge_tick59(owner);
#endif
    bool active=has_effects(owner);
#ifdef MINI_CONTACTS35
    if(active)mini_player_hint35=owner;
    else if(mini_player_hint35==owner)mini_player_hint35=0;
#endif
    return active;
}
static void capsule_hook(void* physics,const Capsule* hit,const Capsule* chr_hit) {
    Capsule a,b;bool change=false;
    __try {
        if(should_scale(physics)) {
            change=scaled_capsules(hit,chr_hit,true,&a,&b);
            if(!change)++invalid_sizes;
        }
    } __except(1) { ++guarded_faults; }
    if(change) { ++shrinks;update_capsules(physics,&a,&b); }
    else { ++normal_calls;update_capsules(physics,hit,chr_hit); }
}
static void log(const char* text) {
    wchar_t path[1024];u32 n=GetModuleFileNameW(own_module,path,950);
    if(!n||n>=950)return;
    while(n&&path[n-1]!=L'\\'&&path[n-1]!=L'/')--n;
#ifndef RUNTIME_LOG_NAME
#define RUNTIME_LOG_NAME L"cuphead-runtime31.log"
#endif
    const wchar_t name[]=RUNTIME_LOG_NAME;
    for(u32 i=0;i<sizeof(name)/sizeof(wchar_t);++i)path[n+i]=name[i];
    HANDLE f=CreateFileW(path,4,3,0,4,0x80,0);
    if(f==(HANDLE)-1)return;
    u32 count=0,written=0;while(text[count])++count;
    WriteFile(f,text,count,&written,0);CloseHandle(f);
}
static bool bytes_equal(const void* data,const u8* wanted,u32 n) {
    const u8* p=(const u8*)data;for(u32 i=0;i<n;++i)if(p[i]!=wanted[i])return false;
    return true;
}
static bool executable_matches() {
    wchar_t name[512];u32 n=GetModuleFileNameW(0,name,512);
    if(n<13||n>=512)return false;
    const wchar_t expected[]=L"eldenring.exe";
    for(u32 i=0;i<13;++i) {
        wchar_t c=name[n-13+i];if(c>=L'A'&&c<=L'Z')c+=32;
        if(c!=expected[i])return false;
    }
    if(*(unsigned short*)module_base!=0x5a4d)return false;
    u32 pe=*(u32*)(module_base+0x3c);
    if(pe<0x40||pe>0x1000||*(u32*)(module_base+pe)!=0x4550)return false;
    if(*(u32*)(module_base+pe+8)!=PINNED_TIMESTAMP)return false;
    if(*(u32*)(module_base+pe+24+56)!=PINNED_IMAGE_SIZE)return false;
    if(!bytes_equal(module_base+0x464750,UPDATE_SIGNATURE,sizeof(UPDATE_SIGNATURE)))return false;
    if(*(void**)(module_base+0x2a81cb0+8)!=module_base+PLAYER_DTOR)return false;
    return bytes_equal(module_base+0x461790,CALL_SIGNATURE,sizeof(CALL_SIGNATURE));
}
static bool install() {
    if(!executable_matches())return false;
    u8* site=module_base+0x461790;
    u64 anchor=(u64)site&~65535ULL;
    u8* relay=0;
    for(u64 delta=65536;delta<0x70000000ULL && !relay;delta+=65536) {
        relay=(u8*)VirtualAlloc((void*)(anchor+delta),4096,0x3000,4);
        if(!relay && anchor>delta)relay=(u8*)VirtualAlloc((void*)(anchor-delta),4096,0x3000,4);
    }
    if(!relay)return false;
    // RIP-relative indirect jump preserves every argument register and return address.
    relay[0]=0xff;relay[1]=0x25;*(u32*)(relay+2)=0;*(void**)(relay+6)=(void*)&capsule_hook;
    u32 old=0;
    if(!VirtualProtect(relay,4096,0x20,&old)) {VirtualFree(relay,0,0x8000);return false;}
    FlushInstructionCache(GetCurrentProcess(),relay,14);
    i64 relative=(i64)relay-(i64)(site+5);
    if(relative<-2147483648LL||relative>2147483647LL) {VirtualFree(relay,0,0x8000);return false;}
    update_capsules=(UpdateCapsules)(module_base+0x464750);
    if(!VirtualProtect(site,5,0x40,&old)) {VirtualFree(relay,0,0x8000);return false;}
    // One 32-bit store, inside a cache line; retain the native CALL opcode.
    *(volatile int*)(site+1)=(int)relative;
    installed_displacement=(int)relative;
    u32 ignored=0;VirtualProtect(site,5,old,&ignored);
    FlushInstructionCache(GetCurrentProcess(),site,5);
    return true;
}
static u32 __stdcall initialize(void*) {
    module_base=(u8*)GetModuleHandleW(0);
    if(!install()) { log("DISABLED: executable/signature mismatch or hook installation failed.\r\n");return 0; }
    log("INSTALLED: mini physics width 0.6; native height handling retained. Damage hurtboxes are not verified.\r\n");
    u32 old_shrinks=0,old_faults=0;
    for(;;) {
        Sleep(1000);
        if(*(int*)(module_base+0x461791)!=installed_displacement) {
            log("DISABLED: another component replaced the hook. No automatic repatching.\r\n");return 0;
        }
        if(shrinks!=old_shrinks) {old_shrinks=shrinks;log("MINI: native capsule updater called with reduced radii.\r\n");}
        if(guarded_faults!=old_faults) {old_faults=guarded_faults;log("GUARD: rejected an invalid pointer; native call retained.\r\n");}
    }
}
extern "C" __declspec(dllexport) int CupheadTestScale31(const Capsule* a,const Capsule* b,int mini,Capsule* oa,Capsule* ob) {
    return scaled_capsules(a,b,mini!=0,oa,ob)?1:0;
}
extern "C" __declspec(dllexport) int CupheadTestEffects31(void* owner) {
    __try{return has_effects(owner)?1:0;}__except(1){return -1;}
}
static Capsule captured_hit,captured_chr;
static void capture_capsules(void*,const Capsule* a,const Capsule* b) {captured_hit=*a;captured_chr=*b;}
extern "C" __declspec(dllexport) int CupheadTestHook31(void* physics,void* fake_base,const Capsule* a,const Capsule* b,Capsule* oa,Capsule* ob) {
    // Used only in the isolated test process, never by the mod controller.
    u8* previous_base=module_base;UpdateCapsules previous_update=update_capsules;
    module_base=(u8*)fake_base;update_capsules=capture_capsules;
    u32 before=shrinks;capsule_hook(physics,a,b);*oa=captured_hit;*ob=captured_chr;
    module_base=previous_base;update_capsules=previous_update;
    return shrinks!=before?1:0;
}
extern "C" int __stdcall DllMain(void* self,u32 reason,void*) {
    if(reason==1) {
        own_module=self;DisableThreadLibraryCalls(self);
        wchar_t name[512];u32 n=GetModuleFileNameW(0,name,512);
        // Unit tests load this DLL in Python; never install in that process.
        if(n>=13&&n<512) {
            const wchar_t expected[]=L"eldenring.exe";bool match=true;
            for(u32 i=0;i<13;++i)if(name[n-13+i]!=expected[i])match=false;
            if(match) {HANDLE t=CreateThread(0,0,initialize,0,0,0);if(t)CloseHandle(t);}
        }
    }
    return 1;
}
