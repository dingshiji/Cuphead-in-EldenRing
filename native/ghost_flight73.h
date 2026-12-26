// Current-EXE-only candidate, included after rebased Chaser36 helpers.
// Do not place in canonical old-version src/native relocation input.
#include "ghost_motion73.h"
#include "ghost73_build.h"
struct GhostFlight73 {void* bullet;u64 handle,owner;int id;float age;};
static GhostFlight73 ghosts73[128]={};
static volatile long ghost_seen73=0,ghost_acquired73=0,ghost_rejected73=0;
static void* ghost_lock73=0;
static bool ghost_id73(int id) {
    return id>=GHOST_FIRST73&&id<=GHOST_LAST73;
}
static bool ghost_key73(void* state,void* ptr,Chaser36* key) {
    __try {
        u8* b=(u8*)ptr;
        if(!b||*(void**)b!=module_base+0x2a2aed0||state!=b+0xdc0)return false;
        int id=*(int*)(b+0xdd0);if(!ghost_id73(id))return false;
        const u8* row=*(const u8**)(b+0xdc8);if(!row)return false;
        if(*(int*)(row+0x64)!=0||(*(u8*)(row+0x9a)&7)!=0)return false;
        const int* states=*(const int**)(b+0x498);u32 ix=*(u32*)(b+0x4a0);
        if(!states||ix>=8||states[ix]!=2||!(*(u8*)(b+0xd80)&1)||(*(u8*)(b+0xd80)&0x84))return false;
        key->bullet=b;key->handle=*(u64*)(b+8);key->owner=*(u64*)(b+0x4c0);key->id=id;key->kind=1;
        return true;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool ghost_same73(void* state,void* ptr,const Chaser36& before) {
    Chaser36 after={};return ghost_key73(state,ptr,&after)&&
        before.handle==after.handle&&before.owner==after.owner&&before.id==after.id;
}
static void ghost_before_fly_impl73(void* state,void* ptr,float dt) {
    if(!enabled32||!(dt>0&&dt<=.1f)||!think_lookup36||!search36||!target_copy36||
       !target_destroy36||!target_position36||!resolve32)return;
    Chaser36 key={};if(!ghost_key73(state,ptr,&key)||!player_mode32(ptr))return;
    u8* b=(u8*)ptr;GhostFlight73* slot=0;
    for(u32 i=0;i<128;++i)if(ghosts73[i].bullet==ptr&&ghosts73[i].handle==key.handle&&
        ghosts73[i].owner==key.owner&&ghosts73[i].id==key.id){slot=&ghosts73[i];break;}
    if(!slot) {
        for(u32 i=0;i<128;++i) {
            Chaser36 live={};GhostFlight73& old=ghosts73[i];
            if(!old.bullet||!ghost_key73((u8*)old.bullet+0xdc0,old.bullet,&live)||
               old.handle!=live.handle||old.owner!=live.owner||old.id!=live.id) {
                slot=&old;*slot={ptr,key.handle,key.owner,key.id,0};break;
            }
        }
    }
    if(!slot){_InterlockedIncrement(&ghost_rejected73);return;}
    slot->age+=dt;_InterlockedIncrement(&ghost_seen73);
    __declspec(align(16)) u8 candidate[0x50]={};
    __try {
        bool acquired=false;
        // Preserve the launch target while alive; search only when absent/dead.
        if(candidate36(b+0xd30,b,key)) {target_copy36(candidate,b+0xd30);acquired=true;}
        else if(slot->age>=1.1f) {
            bool lookup=false;
            if(search_layout36(b,&lookup)) {
                if(lookup)think_lookup36(b+0xb48,9900020,-1,-1);
                if(lookup_valid36(b)){search36(b,candidate,dt);acquired=candidate36(candidate,b,key);}
            }
        }
        if(ghost_same73(state,ptr,key)) {
        GhostVector73 target={},position={},velocity={};
        __declspec(align(16)) float point[4]={};
        if(acquired) {
            target_position36(candidate,point);target={point[0],point[1],point[2]};
            target_copy36(b+0xd30,candidate);_InterlockedIncrement(&ghost_acquired73);
        }
        float* pos=(float*)(b+0x10);position={pos[0],pos[1],pos[2]};
        if(ghost_motion73(slot->age,dt,position,acquired?&target:0,&velocity)) {
            steering_flag36(b,false); // Our velocity owns orbit; native collision remains.
            float* v=(float*)(b+0x30);v[0]=velocity.x;v[1]=velocity.y;v[2]=velocity.z;
        }
        }
    } __finally {target_destroy36(candidate);}
}
static void ghost_before_fly73(void* state,void* ptr,float dt) {
    Chaser36 key={};if(!ghost_key73(state,ptr,&key))return;
    // Native bullet updates may run on workers. Serialize only our private state.
    AcquireSRWLockExclusive(&ghost_lock73);
    __try {
        __try {ghost_before_fly_impl73(state,ptr,dt);}
        __except(1) {_InterlockedIncrement(&fault_count32);}
    } __finally {ReleaseSRWLockExclusive(&ghost_lock73);}
}
extern "C" __declspec(dllexport) int CupheadTestGhostMotion73(float age,float dt,
    const GhostVector73* p,const GhostVector73* t,GhostVector73* v) {return ghost_motion73(age,dt,*p,t,v);}
extern "C" __declspec(dllexport) int CupheadTestGhostId73(int id) {return ghost_id73(id);}
extern "C" __declspec(dllexport) void CupheadTestGhostStep73(void* state,void* ptr,float dt) {ghost_before_fly73(state,ptr,dt);}
extern "C" __declspec(dllexport) void CupheadTestGhostReset73() {
    AcquireSRWLockExclusive(&ghost_lock73);
    for(u32 i=0;i<128;++i)ghosts73[i]={};
    ghost_seen73=ghost_acquired73=ghost_rejected73=0;
    ReleaseSRWLockExclusive(&ghost_lock73);
}
