// Single-player campaign helper, pinned to the inspected game PE. See build report.
// Reuse the independently tested mini capsule hook without installing its worker.
#ifndef RUNTIME_LOG_NAME
#define RUNTIME_LOG_NAME L"cuphead-runtime32.log"
#endif
#define initialize initialize_mini31
#define DllMain DllMainMini31
#include "cuphead_runtime31.cpp"
#undef initialize
#undef DllMain
#ifdef FAULT_TRACE42
#include "fault_trace42.h"
#endif
#include "runtime32_build.h"
#ifdef DAMAGE_TUNING54
#include "damage_tuning54.h"
#endif
#ifdef CARD_GAUGE59
#include "card_gauge59.h"
#endif
extern "C" {
WIN void __stdcall AcquireSRWLockExclusive(void*);
WIN void __stdcall ReleaseSRWLockExclusive(void*);
WIN u64 __stdcall GetTickCount64();
WIN HANDLE __stdcall CreateEventW(void*,int,int,const wchar_t*);
WIN int __stdcall SetEvent(HANDLE);
WIN u32 __stdcall WaitForSingleObject(HANDLE,u32);
WIN void* __stdcall LoadLibraryW(const wchar_t*);
WIN void* __stdcall GetProcAddress(void*,const char*);
long _InterlockedIncrement(volatile long*);
}
#pragma intrinsic(_InterlockedIncrement)
typedef u8 (*Damage32)(void*,void*,void*);
typedef u8 (*Fly32)(void*,void*,float);
typedef void* (*Resolve32)(u64);
static Damage32 native_damage32=0;
static Fly32 native_fly32=0;
static Resolve32 resolve32=0;
static volatile long hit_count32=0;
static volatile long fault_count32=0;
static volatile long enabled32=0;
static HANDLE audio_event32=0;
static void* state_lock32=0; // SRWLOCK_INIT
static int damage_displacement32=0;
struct Key32 {void* bullet;u64 handle;int id;float age;float velocity[3];};
struct Stop32 {void* bullet;u64 handle;int id;float age;float left;float resume[3];u64 seen;};
static Stop32 stops32[128];
static bool ex_id32(int id) {
    for(u32 i=0;i<sizeof(EX_RANGES32)/sizeof(EX_RANGES32[0]);++i)
        if(id>=EX_RANGES32[i][0]&&id<=EX_RANGES32[i][1])return true;
    return false;
}
static bool key32(void* bullet,Key32* key) {
    __try {
        if(!bullet||*(void**)bullet!=module_base+0x2a2aed0)return false;
        int id=*(int*)((u8*)bullet+0xdd0);
        if(!ex_id32(id))return false;
        float age=*(float*)((u8*)bullet+0xb10);
        if(!(age>=0&&age<60))return false;
        key->bullet=bullet;key->id=id;key->age=age;key->handle=*(u64*)((u8*)bullet+8);
        const float* v=(float*)((u8*)bullet+0x30);
        for(u32 i=0;i<3;++i) {if(!(v[i]>-1000&&v[i]<1000))return false;key->velocity[i]=v[i];}
        return true;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool player_mode32(void* bullet) {
    u64 handle=0;
    __try {handle=*(u64*)((u8*)bullet+0x4c0);} __except(1) {return false;}
    // The engine resolver is called normally; never swallow its own exceptions.
    void* owner=resolve32(handle);
    __try {
        if(!owner||*(void**)owner!=module_base+0x2a81cb0)return false;
        const u8* effect=*(const u8**)((u8*)owner+0x178);
        if(!effect)return false;
        const u8* n=*(const u8**)(effect+8);
        for(u32 i=0;n&&i<512;++i) {
            if(*(int*)(n+8)==9900000)return true;
            const u8* next=*(const u8**)(n+0x30);if(next==n)break;n=next;
        }
    } __except(1) {_InterlockedIncrement(&fault_count32);}
    return false;
}
static bool hp32(void* target,int* hp) {
    __try {
        if(!target)return false;
        u8* modules=*(u8**)((u8*)target+0x190);if(!modules)return false;
        u8* data=*(u8**)modules;if(!data||*(void**)(data+8)!=target)return false;
        int value=*(int*)(data+0x138),max=*(int*)(data+0x13c);
        if(max<=0||max>10000000||value<0||value>max)return false;
        *hp=value;return true;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool velocity32(void* bullet,const float* v,float ratio) {
    __try {float* dst=(float*)((u8*)bullet+0x30);for(u32 i=0;i<3;++i)dst[i]=v[i]*ratio;return true;}
    __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool normalized32(const float* v,float* out) {
    float sq=v[0]*v[0]+v[1]*v[1]+v[2]*v[2];if(!(sq>0.000001f&&sq<3000000))return false;
    // Positive IEEE-754 square-root estimate, then Newton refinement; no CRT dependency.
    union {float f;u32 u;} seed;seed.f=sq;seed.u=(seed.u>>1)+0x1fc00000;
    float root=seed.f;for(u32 i=0;i<5;++i)root=0.5f*(root+sq/root);
    for(u32 i=0;i<3;++i)out[i]=v[i]*(30.0f/root);
    return true;
}
static Stop32* find32(const Key32& k,bool create,u64 now) {
    Stop32* free_slot=0;
    for(u32 i=0;i<128;++i) {
        Stop32* s=stops32+i;
        if(s->bullet==k.bullet) {
            if(s->handle==k.handle&&s->id==k.id&&k.age+0.0001f>=s->age&&now-s->seen<2000)return s;
            s->bullet=0; // A reused pool object or a reset lifetime must not inherit a stop.
        }
        if(!s->bullet||now-s->seen>=2000)free_slot=s;
    }
    if(create&&free_slot) {
        memset(free_slot,0,sizeof(Stop32));free_slot->bullet=k.bullet;free_slot->handle=k.handle;
        free_slot->id=k.id;free_slot->age=k.age;free_slot->seen=now;return free_slot;
    }
    return 0;
}
static bool on_damage32(const Key32& k) {
    bool accepted=false;u64 now=GetTickCount64();
    AcquireSRWLockExclusive(&state_lock32);
    Stop32* s=find32(k,true,now);
    if(s) {
        bool direction=normalized32(k.velocity,s->resume);
        if(!direction) {float copy[3]={s->resume[0],s->resume[1],s->resume[2]};direction=normalized32(copy,s->resume);}
        if(direction) {
            s->age=k.age;s->left=0.125f;s->seen=now;
            accepted=velocity32(k.bullet,s->resume,0);
        }
        if(!accepted)s->bullet=0;
    }
    ReleaseSRWLockExclusive(&state_lock32);
    if(accepted) {_InterlockedIncrement(&hit_count32);if(audio_event32)SetEvent(audio_event32);}
    return accepted;
}
#ifdef CHOMP_VISUAL33
#include "chomp_hit33.h"
#endif
#ifdef MINI_CONTACTS34
#include "mini_contacts34.h"
#endif
#ifdef CHASER_SEARCH36
#include "chaser_search36.h"
#include "ghost_flight73.h"
#include "lobber_bounce73.h"
#endif
#ifdef HIT_ENERGY38
#include "hit_energy38.h"
#endif
#ifdef PARRY_ABSORB40
#include "parry_absorb40.h"
#endif
static u8 damage_hook32(void* info,void* target,void* bullet) {
    Key32 before={};int hp_before=0;
    bool tracked=enabled32&&key32(bullet,&before)&&player_mode32(bullet)&&hp32(target,&hp_before)&&hp_before>0;
#ifdef CHASER_SEARCH36
    Chaser36 chaser={};int chaser_hp=0;
    bool chaser_hit=enabled32&&chaser_key36((u8*)bullet+0xdc0,bullet,&chaser)&&player_mode32(bullet)&&hp32(target,&chaser_hp)&&chaser_hp>0;
#endif
    u8 result=0;
#ifdef HIT_ENERGY38
    EnergyKey38 energy_key={};EnergyFrame38 energy_frame={};
    bool energy_frame_active=enabled32&&energy_begin38(&energy_frame,target);
    bool energy_tracked=energy_frame_active&&energy_frame.hp_valid&&energy_frame.hp>0&&
        energy_key38(bullet,&energy_key)&&energy_owner_live38(energy_key,target);
    __try {
#endif
#ifdef CHOMP_VISUAL33
        result=invoke_damage33(info,target,bullet,tracked,hp_before);
#else
        result=native_damage32(info,target,bullet);
#endif
#ifdef HIT_ENERGY38
    } __finally {if(energy_frame_active)energy_end38(&energy_frame,&energy_key,energy_tracked);}
#endif
    if(tracked) {
        Key32 after={};int hp_after=0;
        if(hp32(target,&hp_after)&&hp_after<hp_before&&key32(bullet,&after)&&
           after.handle==before.handle&&after.id==before.id&&after.age+0.0001f>=before.age)on_damage32(before);
    }
#ifdef CHASER_SEARCH36
    int current_hp=0;
    if(chaser_hit&&hp32(target,&current_hp)&&current_hp<chaser_hp)_InterlockedIncrement(&chaser_hits36);
#endif
    return result;
}
static bool update_stop32(const Key32& k,float dt,bool before_native) {
    if(!(dt>=0&&dt<=1))return false;
    bool changed=false;u64 now=GetTickCount64();
    AcquireSRWLockExclusive(&state_lock32);
    Stop32* s=find32(k,false,now);
    if(s) {
        s->age=k.age;s->seen=now;
        if(before_native) {
            // Keep native steering/acceleration calculations away from a zero direction.
            changed=velocity32(k.bullet,s->resume,1);
        } else {
            float move=dt-s->left;
            float ratio=dt>0?(move>0?move/dt:0):0;
            if(ratio>1)ratio=1;
            changed=velocity32(k.bullet,s->resume,ratio);
            s->left=s->left>dt?s->left-dt:0;
            // Retain one final full-speed frame after fractional resumption, then release.
            if(ratio>=1||!changed)s->bullet=0;
        }
    }
    ReleaseSRWLockExclusive(&state_lock32);return changed;
}
static u8 fly_hook32(void* state,void* bullet,float dt) {
#ifdef CHASER_SEARCH36
    chaser_before_fly36(state,bullet,dt);
    ghost_before_fly73(state,bullet,dt);
    lobber_before_fly73(state,bullet,dt);
#endif
    Key32 key={};bool tracked=enabled32&&(u8*)state==(u8*)bullet+0xdc0&&key32(bullet,&key);
    if(tracked)update_stop32(key,dt,true);
    u8 result=native_fly32(state,bullet,dt);
    if(tracked&&key32(bullet,&key))update_stop32(key,dt,false);
    return result;
}
static bool signatures32() {
    return
#ifdef PARRY_ABSORB40
        parry_signatures40()&&
#endif
#ifdef CHASER_SEARCH36
        signatures_chaser36()&&
#endif
#ifdef MINI_CONTACTS35
        signatures35()&&
#endif
#ifdef MINI_CONTACTS34
        signatures34()&&
#endif
#ifdef CHOMP_VISUAL33
        signatures33()&&
#endif
        bytes_equal(module_base+0x51be01,DAMAGE_CALL32,sizeof(DAMAGE_CALL32))&&
        bytes_equal(module_base+0x38b300,DAMAGE_ENTRY32,sizeof(DAMAGE_ENTRY32))&&
        bytes_equal(module_base+0x3939e0,FLY_ENTRY32,sizeof(FLY_ENTRY32))&&
        bytes_equal(module_base+0x62f360,RESOLVE_ENTRY32,sizeof(RESOLVE_ENTRY32))&&
        *(void**)(module_base+0x2a2a550)==module_base+0x3939e0;
}
static bool install_ex32() {
    // All addresses/signatures have been checked before either feature is installed.
    u8* site=module_base+0x51be01;u64 anchor=(u64)site&~65535ULL;u8* relay=0;
    for(u64 delta=65536;delta<0x70000000ULL&&!relay;delta+=65536) {
        relay=(u8*)VirtualAlloc((void*)(anchor+delta),4096,0x3000,4);
        if(!relay&&anchor>delta)relay=(u8*)VirtualAlloc((void*)(anchor-delta),4096,0x3000,4);
    }
    if(!relay)return false;
    relay[0]=0xff;relay[1]=0x25;*(u32*)(relay+2)=0;*(void**)(relay+6)=(void*)&damage_hook32;
    u32 old=0;if(!VirtualProtect(relay,4096,0x20,&old)){VirtualFree(relay,0,0x8000);return false;}
    FlushInstructionCache(GetCurrentProcess(),relay,14);
    i64 rel=(i64)relay-(i64)(site+5);if(rel<-2147483648LL||rel>2147483647LL)return false;
    native_damage32=(Damage32)(module_base+0x38b300);native_fly32=(Fly32)(module_base+0x3939e0);
    resolve32=(Resolve32)(module_base+0x62f360);
#ifdef CHASER_SEARCH36
    bind_chaser36();
#endif
    if(!VirtualProtect(site,5,0x40,&old))return false;
    *(volatile int*)(site+1)=(int)rel;damage_displacement32=(int)rel;
    u32 ignored=0;VirtualProtect(site,5,old,&ignored);FlushInstructionCache(GetCurrentProcess(),site,5);
    void** slot=(void**)(module_base+0x2a2a550);
    if(!VirtualProtect(slot,8,4,&old))return false;
    *(void* volatile*)slot=(void*)&fly_hook32;
    VirtualProtect(slot,8,old,&ignored);
#ifdef CHOMP_VISUAL33
    if(!install_impact33())return false;
#endif
#ifdef MINI_CONTACTS34
    if(!install_contacts34())return false;
#endif
#ifdef MINI_CONTACTS35
    if(!install_capture35())return false;
#endif
#ifdef PARRY_ABSORB40
    if(!install_parry40())return false;
#endif
    enabled32=1;return true;
}
static u32 __stdcall initialize32(void*) {
    module_base=(u8*)GetModuleHandleW(0);
#ifdef FAULT_TRACE42
    log(init_fault_trace42()?"TRACE42: first-chance AV observer active; exceptions are NOT swallowed.\r\n":
        "TRACE42: observer registration unavailable.\r\n");
#endif
#ifdef HIT_ENERGY38
    if(!energy_init38())log("ENERGY38: counter initialization unavailable; legacy receipt path retained.\r\n");
#endif
    if(!executable_matches()||!signatures32()||!install()||!install_ex32()) {
        log("DISABLED: version/signature/installation check failed; EX remains native.\r\n");return 0;
    }
    audio_event32=CreateEventW(0,0,0,0);
#ifdef DAMAGE_TUNING54
    tuning_runtime54=true;
    log("TUNING54: waiting for Cuphead player and validated mod-only parameter rows.\r\n");
#endif
#ifdef CARD_GAUGE59
    gauge_runtime59=true;
#endif
#ifdef HIT_ENERGY38
    energy_worker38();
#endif
    typedef int (__stdcall* PlaySound32)(const wchar_t*,void*,u32);
    void* sound_dll=LoadLibraryW(L"winmm.dll");
    PlaySound32 sound=sound_dll?(PlaySound32)GetProcAddress(sound_dll,"PlaySoundW"):0;
    wchar_t path[1024];u32 n=GetModuleFileNameW(own_module,path,900);
    if(!n||n>=900)n=0;else while(n&&path[n-1]!=L'\\'&&path[n-1]!=L'/')--n;
    const wchar_t tail[]=L"audio\\sfx_player_plane_ex_chomp_01.wav";
    for(u32 i=0;i<sizeof(tail)/sizeof(wchar_t);++i)path[n+i]=tail[i];
    u32 digit=0;for(u32 i=0;tail[i];++i)if(tail[i]==L'1')digit=n+i;
#ifdef PARRY_ABSORB40
    log("INSTALLED: pink-only parry absorption and native contact burst, plus cumulative energy, Chaser, mini and plane EX. Gameplay verification pending.\r\n");
#elif defined(HIT_ENERGY38)
    log("INSTALLED: cumulative actual-HP-hit energy counter, Chaser acquisition, mini convex filter and plane EX. Gameplay verification pending.\r\n");
#elif defined(CHASER_SEARCH36)
    log("INSTALLED: Chaser flight-stage native enemy acquisition, mini convex contact filter and plane EX. Gameplay verification pending.\r\n");
#elif defined(MINI_CONTACTS35)
    log("INSTALLED: mini native convex sweep contact filter, mini physics width and Peashot EX stop/audio/star. Gameplay verification pending.\r\n");
#elif defined(MINI_CONTACTS34)
    log("INSTALLED: mini sphere-projectile contact filter before native hit history; mini physics width; Peashot EX stop/audio/star. Gameplay verification pending.\r\n");
#elif defined(CHOMP_VISUAL33)
    log("INSTALLED: mini width 0.6; plane Peashot EX actual-HP-hit stop/audio/star, solid animated rocket. Gameplay verification pending.\r\n");
#else
    log("INSTALLED: mini width 0.6; plane Peashot EX actual-HP-hit stop 0.125s and chomp audio. Gameplay verification pending.\r\n");
#endif
    long old_hits=0;u32 old_shrinks=0,clip=0;u64 next_check=0;
#ifdef PARRY_ABSORB40
    long old_parry_bursts=0,old_parry_filtered=0;
#endif
#ifdef CHASER_SEARCH36
    long old_chaser_search=0,old_chaser_selected=0,old_chaser_hits=0;bool saw_chaser=false,saw_chaser_layout_failure=false;
#endif
#ifdef MINI_CONTACTS34
    long old_mini_misses=0;
#endif
    for(;;) {
#ifdef HIT_ENERGY38
        if(audio_event32)WaitForSingleObject(audio_event32,50);else Sleep(50);
        energy_worker38();
#else
        if(audio_event32)WaitForSingleObject(audio_event32,1000);else Sleep(1000);
#endif
        if(GetTickCount64()>=next_check) {
            next_check=GetTickCount64()+1000;
            if(
#ifdef PARRY_ABSORB40
               !parry_intact40()||
#endif
#ifdef MINI_CONTACTS35
               !capture_intact35()||
#endif
#ifdef MINI_CONTACTS34
               !contacts_intact34()||
#endif
#ifdef CHOMP_VISUAL33
               !impact_hook_intact33()||
#endif
               *(int*)(module_base+0x461791)!=installed_displacement||
               *(int*)(module_base+0x51be02)!=damage_displacement32||
               *(void**)(module_base+0x2a2a550)!=(void*)&fly_hook32) {
                enabled32=0;log("DISABLED: a hook was replaced; no automatic repatching.\r\n");return 0;
            }
            if(shrinks!=old_shrinks) {old_shrinks=shrinks;log("MINI: native capsule updater received reduced radii.\r\n");}
#ifdef PARRY_ABSORB40
            if(parry_bursts40!=old_parry_bursts){old_parry_bursts=parry_bursts40;log("PARRY_BURST: native pink erase FX requested at absorbed projectile; child spawning skipped.\r\n");}
            if(parry_filtered40!=old_parry_filtered){old_parry_filtered=parry_filtered40;log("PARRY_FILTER: non-pink projectile retained outside Cuphead parry whitelist.\r\n");}
#endif
#ifdef CHASER_SEARCH36
            if(chaser_seen36&&!saw_chaser){saw_chaser=true;log("CHASER_SEEN: whitelisted Cuphead travelling projectile entered flight update.\r\n");}
            if(chaser_layout_rejected36&&!saw_chaser_layout_failure){saw_chaser_layout_failure=true;log("CHASER_LAYOUT_DISABLED: targeting owner/system layout mismatch; this projectile kept native behavior.\r\n");}
            if(chaser_searched36!=old_chaser_search){old_chaser_search=chaser_searched36;log("CHASER_SEARCH: native enemy search executed after initial straight segment.\r\n");}
            if(chaser_selected36!=old_chaser_selected){old_chaser_selected=chaser_selected36;log("CHASER_TARGET: living enemy target acquired within 60m; native steering enabled.\r\n");}
            if(chaser_hits36!=old_chaser_hits){old_chaser_hits=chaser_hits36;log("CHASER_HIT: target HP decreased during native damage callback.\r\n");}
#endif
#ifdef MINI_CONTACTS34
            if(mini_missed34!=old_mini_misses){old_mini_misses=mini_missed34;log("MINI_DODGE: attack missed mini body; contact omitted before hit history/damage/projectile death.\r\n");}
#endif
        }
        if(hit_count32!=old_hits) {
            old_hits=hit_count32;
            if(sound&&n&&digit) {path[digit]=(wchar_t)(L'1'+(clip++%8));sound(path,0,0x20003);}
            log("EX_HIT: target HP decreased; projectile stop and sound requested.\r\n");
        }
    }
}
// Test entrypoints only exercise this code in an isolated non-game process.
extern "C" __declspec(dllexport) int CupheadTestId32(int id) {return ex_id32(id);}
extern "C" __declspec(dllexport) void CupheadTestReset32(void* base) {
    module_base=(u8*)base;memset(stops32,0,sizeof(stops32));hit_count32=0;enabled32=1;
}
extern "C" __declspec(dllexport) int CupheadTestHit32(void* bullet) {Key32 k={};return key32(bullet,&k)&&on_damage32(k);}
extern "C" __declspec(dllexport) int CupheadTestTick32(void* bullet,float dt) {
    Key32 k={};return key32(bullet,&k)&&update_stop32(k,dt,false);
}
extern "C" __declspec(dllexport) int CupheadTestCount32() {return hit_count32;}
extern "C" __declspec(dllexport) u8 CupheadTestDamage32(void* info,void* target,void* bullet,Damage32 fn,Resolve32 resolver) {
    native_damage32=fn;resolve32=resolver;return damage_hook32(info,target,bullet);
}
extern "C" __declspec(dllexport) u8 CupheadTestFly32(void* state,void* bullet,float dt,Fly32 fn) {
    native_fly32=fn;return fly_hook32(state,bullet,dt);
}
extern "C" int __stdcall DllMain(void* self,u32 reason,void*) {
#ifdef FAULT_TRACE42
    if(reason==0)remove_fault_trace42();
#endif
    if(reason==1) {
        own_module=self;DisableThreadLibraryCalls(self);
        wchar_t name[512];u32 n=GetModuleFileNameW(0,name,512);
        if(n>=13&&n<512) {
            const wchar_t expected[]=L"eldenring.exe";bool match=true;
            for(u32 i=0;i<13;++i)if(name[n-13+i]!=expected[i])match=false;
            if(match){HANDLE t=CreateThread(0,0,initialize32,0,0,0);if(t)CloseHandle(t);}
        }
    }
    return 1;
}
