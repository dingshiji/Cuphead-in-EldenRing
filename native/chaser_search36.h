// Flight-stage acquisition for exactly the campaign's Cuphead Chaser rows.
// Uses native bullet targeting, target references, steering and collision.
// Keep autoSearchNPCThinkID=0: positive IDs select funnel state sequences and
// network launch messages. Bind a private lookup in the constructed AI owner.
typedef void (*ThinkLookup36)(void*,int,int,int);
typedef void* (*Search36)(void*,void*,float);
typedef void* (*TargetCopy36)(void*,const void*);
typedef void (*TargetDestroy36)(void*);
typedef void* (*TargetPosition36)(void*,void*);
static ThinkLookup36 think_lookup36=0;
static Search36 search36=0;
static TargetCopy36 target_copy36=0;
static TargetDestroy36 target_destroy36=0;
static TargetPosition36 target_position36=0;
static volatile long chaser_searched36=0,chaser_selected36=0,chaser_hits36=0;
static volatile long chaser_seen36=0,chaser_layout_rejected36=0;
struct Chaser36 {void* bullet;u64 handle,owner;int id,kind;float distance,begin;};
static int chaser_kind36(int id) {
    u32 lo=0,hi=sizeof(CHASER_IDS36)/sizeof(CHASER_IDS36[0]);
    while(lo<hi) {
        u32 mid=lo+(hi-lo)/2;int key=CHASER_IDS36[mid][0];
        if(id<key)hi=mid;else if(id>key)lo=mid+1;else return CHASER_IDS36[mid][1];
    }
    return 0;
}
static bool chaser_key36(void* state,void* ptr,Chaser36* out) {
    __try {
        u8* b=(u8*)ptr;
        if(!b||*(void**)b!=module_base+0x2a2aed0||state!=b+0xdc0)return false;
        int id=*(int*)(b+0xdd0),kind=chaser_kind36(id);if(!kind)return false;
        const u8* row=*(const u8**)(b+0xdc8);if(!row)return false;
        if(*(int*)(row+0x64)!=0||(*(u8*)(row+0x9a)&7)!=0)return false;
        const int* states=*(const int**)(b+0x498);u32 ix=*(u32*)(b+0x4a0);
        if(!states||ix>=8||states[ix]!=2||!(*(u8*)(b+0xd80)&1)||(*(u8*)(b+0xd80)&0x84))return false;
        // +b10 is accumulated travel distance, confirmed at native 0x39f945.
        float distance=*(float*)(b+0xb10),begin=*(float*)(row+0x40);
        if(!(distance>=0&&distance<=1000&&begin>=0&&begin<=10))return false;
        out->bullet=b;out->handle=*(u64*)(b+8);out->owner=*(u64*)(b+0x4c0);
        out->id=id;out->kind=kind;out->distance=distance;out->begin=begin;
        return true;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool search_layout36(u8* b,bool* lookup_needed) {
    __try {
        if(*(void**)(b+0xb30)!=module_base+0x2a2c570||*(void**)(b+0xb38)!=b||
           *(u64*)(b+0xb40)!=*(u64*)(b+0x4c0)||
           *(void**)(b+0xb60)!=module_base+0x2a20008||*(void**)(b+0xb68)!=b+0xb30||
           *(void**)(b+0xb70)!=module_base+0x2a20420||*(void**)(b+0xb78)!=b+0xb30)return false;
        *lookup_needed=*(int*)(b+0xb48)!=9900020||!*(void**)(b+0xb50);
        return true;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool lookup_valid36(u8* b) {
    __try {return *(int*)(b+0xb48)==9900020&&*(void**)(b+0xb50)!=0;}
    __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static void steering_flag36(u8* b,bool enabled) {
    __try {if(enabled)b[0xd80]|=8;else b[0xd80]&=(u8)~8;}
    __except(1) {_InterlockedIncrement(&fault_count32);}
}
static bool candidate36(u8* candidate,u8* b,const Chaser36& key) {
    u64 handle=0;
    __try {
        // Character-target factory emits type 2. Reject empty/static points.
        if(candidate[0]!=2)return false;
        handle=*(u64*)(candidate+8);
        if((u32)handle==0xffffffffU||handle==key.owner)return false;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
    void* target=resolve32(handle);int hp=0;
    __try {if(!target||*(void**)target==module_base+0x2a81cb0)return false;}
    __except(1) {_InterlockedIncrement(&fault_count32);return false;}
    if(!hp32(target,&hp)||hp<=0)return false;
    __declspec(align(16)) float point[4]={};
    target_position36(candidate,point);
    __try {
        double sq=0;
        for(u32 i=0;i<3;++i) {
            float p=point[i],origin=((float*)(b+0x10))[i];
            if(!(p>-1000000&&p<1000000&&origin>-1000000&&origin<1000000))return false;
            double delta=(double)p-origin;sq+=delta*delta;
        }
        return sq<=3600.0;
    } __except(1) {_InterlockedIncrement(&fault_count32);return false;}
}
static bool same_chaser36(const Chaser36& before) {
    Chaser36 after={};return chaser_key36((u8*)before.bullet+0xdc0,before.bullet,&after)&&
        before.handle==after.handle&&before.id==after.id&&before.owner==after.owner;
}
static void chaser_before_fly36(void* state,void* ptr,float dt) {
    if(!enabled32||!(dt>0&&dt<=1)||!think_lookup36||!search36||!target_copy36||
       !target_destroy36||!target_position36||!resolve32)return;
    Chaser36 key={};if(!chaser_key36(state,ptr,&key)||!player_mode32(ptr))return;
    _InterlockedIncrement(&chaser_seen36);
    u8* b=(u8*)ptr;
    bool lookup_needed=false;
    if(!search_layout36(b,&lookup_needed)){_InterlockedIncrement(&chaser_layout_rejected36);return;}
    // Same distance boundary as native 0x398280; no life/state/velocity writes.
    if(key.distance<=key.begin){steering_flag36(b,false);return;}
    if(lookup_needed)think_lookup36(b+0xb48,9900020,-1,-1);
    if(!lookup_valid36(b))return;
    __declspec(align(16)) u8 candidate[0x50]={};
    search36(b,candidate,dt);
    _InterlockedIncrement(&chaser_searched36);
    __try {
        if(same_chaser36(key)) {
            bool acquired=candidate36(candidate,b,key);
            if(acquired) {
                target_copy36(b+0xd30,candidate); // Native reference counting.
                _InterlockedIncrement(&chaser_selected36);
            }
            steering_flag36(b,acquired);
        }
    } __finally {target_destroy36(candidate);}
}
static bool signatures_chaser36() {
    for(u32 i=0;i<sizeof(CHASER_FUNCTIONS36)/sizeof(CHASER_FUNCTIONS36[0]);++i)
        if(!bytes_equal(module_base+CHASER_FUNCTIONS36[i],CHASER_SIGNATURES36[i],CHASER_SIG_LENGTHS36[i]))return false;
    return *(void**)(module_base+0x2a20018)==module_base+0x33ee40&&
        *(void**)(module_base+0x2a2c5c8)==module_base+0x3ac600;
}
static void bind_chaser36() {
    think_lookup36=(ThinkLookup36)(module_base+0xd45080);
    search36=(Search36)(module_base+0x399b90);
    target_copy36=(TargetCopy36)(module_base+0x393db0);
    target_destroy36=(TargetDestroy36)(module_base+0x393d90);
    target_position36=(TargetPosition36)(module_base+0x394b50);
}
extern "C" __declspec(dllexport) int CupheadTestChaserKind36(int id){return chaser_kind36(id);}
extern "C" __declspec(dllexport) void CupheadTestChaserBind36(ThinkLookup36 a,Search36 b,TargetCopy36 c,TargetDestroy36 d,TargetPosition36 e,Resolve32 f) {
    think_lookup36=a;search36=b;target_copy36=c;target_destroy36=d;target_position36=e;resolve32=f;
    chaser_searched36=0;chaser_selected36=0;chaser_hits36=0;
    chaser_seen36=0;chaser_layout_rejected36=0;
}
extern "C" __declspec(dllexport) void CupheadTestChaserStep36(void* state,void* b,float dt){chaser_before_fly36(state,b,dt);}
extern "C" __declspec(dllexport) int CupheadTestChaserCount36(int kind){return kind==0?chaser_searched36:kind==1?chaser_selected36:chaser_hits36;}
