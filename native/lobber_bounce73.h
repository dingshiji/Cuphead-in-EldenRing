// Current-EXE candidate. Only native-created rebound child rows are adjusted.
// No terrain is guessed here: the Bullet HitBullet chain owns contact spawning.
#include "lobber73_build.h"
struct LobberSeen73 {void* bullet;u64 handle;int id;u64 time;};
static LobberSeen73 lobber_seen73[512]={};
static u32 lobber_cursor73=0;
static void* lobber_lock73=0;
static bool lobber_id73(int id) {return id>=LOBBER_FIRST73&&id<=LOBBER_LAST73;}
static void lobber_before_fly73(void* state,void* ptr,float dt) {
    if(!enabled32||!(dt>0&&dt<=.1f)||!ptr)return;
    __try {
        u8* b=(u8*)ptr;
        if(*(void**)b!=module_base+0x2a2aed0||state!=b+0xdc0)return;
        int id=*(int*)(b+0xdd0);if(!lobber_id73(id)||!player_mode32(ptr))return;
        const int* states=*(const int**)(b+0x498);u32 ix=*(u32*)(b+0x4a0);
        if(!states||ix>=8||states[ix]!=2||!(*(u8*)(b+0xd80)&1)||(*(u8*)(b+0xd80)&0x84))return;
        u64 handle=*(u64*)(b+8),now=GetTickCount64();bool fresh=true;
        AcquireSRWLockExclusive(&lobber_lock73);
        for(u32 i=0;i<512;++i) {
            LobberSeen73& s=lobber_seen73[i];
            if(s.bullet==ptr&&s.handle==handle&&s.id==id&&now-s.time<5000){fresh=false;break;}
        }
        if(fresh)lobber_seen73[lobber_cursor73++%512]={ptr,handle,id,now};
        ReleaseSRWLockExclusive(&lobber_lock73);
        if(!fresh)return;
        float* v=(float*)(b+0x30);float* p=(float*)(b+0x10);
        if(!ghost_finite73(v[0])||!ghost_finite73(v[1])||!ghost_finite73(v[2])||!ghost_finite73(p[1]))return;
        // Preserve travel heading, reduce horizontal momentum, and launch upward.
        float speed=ghost_root73(v[0]*v[0]+v[2]*v[2]);
        float scale=speed>18?18/speed:.84f;
        v[0]*=scale;v[2]*=scale;v[1]=((id-LOBBER_FIRST73)&1)?5.2f:6.4f;
        // Lift by one projectile radius to avoid immediately re-hitting the floor.
        p[1]+=.36f;
    } __except(1) {_InterlockedIncrement(&fault_count32);}
}
extern "C" __declspec(dllexport) void CupheadTestLobberStep73(void* state,void* ptr,float dt) {lobber_before_fly73(state,ptr,dt);}
extern "C" __declspec(dllexport) void CupheadTestLobberReset73() {
    AcquireSRWLockExclusive(&lobber_lock73);
    for(u32 i=0;i<512;++i)lobber_seen73[i]={};lobber_cursor73=0;
    ReleaseSRWLockExclusive(&lobber_lock73);
}
