// Filter queued sphere-projectile contacts BEFORE native hit priority, damage,
// hit history and projectile death. No HP restoration or shared Havok edits.
typedef void (*ContactPrepass34)(void*);
static ContactPrepass34 native_prepass34=0;
static int prepass_displacement34=0;
static volatile long mini_checked34=0,mini_missed34=0;
struct Vec34 {float x,y,z;};
struct Sweep34 {Vec34 a,b;float radius;};
static bool finite34(float x) {return x>=-1000000.0f&&x<=1000000.0f;}
static bool vector34(Vec34 v) {return finite34(v.x)&&finite34(v.y)&&finite34(v.z);}
static double clamp34(double a) {return a<0?0:(a>1?1:a);}
static bool separated34(const Sweep34& attack,const Sweep34& player) {
    if(!vector34(attack.a)||!vector34(attack.b)||!vector34(player.a)||!vector34(player.b)||
       !(attack.radius>=0&&attack.radius<=100)||!(player.radius>0&&player.radius<=10))return false;
    // Closest points between swept center segments. Allowing independent times
    // is conservative: fast player movement cannot create a false rejection.
    double u[3]={double(attack.b.x)-attack.a.x,double(attack.b.y)-attack.a.y,double(attack.b.z)-attack.a.z};
    double v[3]={double(player.b.x)-player.a.x,double(player.b.y)-player.a.y,double(player.b.z)-player.a.z};
    double r[3]={double(attack.a.x)-player.a.x,double(attack.a.y)-player.a.y,double(attack.a.z)-player.a.z};
    double a=0,b=0,c=0,e=0,f=0;
    for(int i=0;i<3;++i){a+=u[i]*u[i];b+=u[i]*v[i];c+=u[i]*r[i];e+=v[i]*v[i];f+=v[i]*r[i];}
    double s=0,t=0;
    if(a<=1e-12) {if(e>1e-12)t=clamp34(f/e);}
    else if(e<=1e-12)s=clamp34(-c/a);
    else {
        double den=a*e-b*b;
        if(den>1e-12*a*e)s=clamp34((b*f-c*e)/den);
        t=(b*s+f)/e;
        if(t<0){t=0;s=clamp34(-c/a);}
        else if(t>1){t=1;s=clamp34((b-c)/a);}
    }
    double distance=0;
    for(int i=0;i<3;++i){double x=r[i]+s*u[i]-t*v[i];distance+=x*x;}
    double radius=double(attack.radius)+player.radius+0.001; // 1 mm conservative tolerance
    return distance>radius*radius;
}
static bool mini_player34(void* target,Sweep34* sweep) {
    __try {
        if(!target||*(void**)target!=module_base+0x2a81cb0)return false;
        u8* effects=*(u8**)((u8*)target+0x178);if(!effects)return false;
        u8* node=*(u8**)(effects+8);bool mode=false,mini=false;
        for(u32 i=0;node&&i<512;++i){
            int id=*(int*)(node+8);if(id==9900000)mode=true;if(id==9900502)mini=true;
            if(mode&&mini)break;
            u8* next=*(u8**)(node+0x30);if(next==node)break;node=next;
        }
        if(!mode||!mini)return false;
        u8* modules=*(u8**)((u8*)target+0x190);if(!modules)return false;
        u8* physics=*(u8**)(modules+0x68);
        if(!physics||*(void**)(physics+8)!=target)return false;
        sweep->a=*(Vec34*)(physics+0x80);sweep->b=*(Vec34*)(physics+0x70);
        if(!vector34(sweep->a)||!vector34(sweep->b))return false;
        float dx=sweep->a.x-sweep->b.x,dy=sweep->a.y-sweep->b.y,dz=sweep->a.z-sweep->b.z;
        if(dx*dx+dy*dy+dz*dz>25)return false; // teleports/scene changes stay native
        // The authored mini fuselage stays centered at Y=.9, independent of
        // the standing player's limb skeleton. Keep the central face/body target.
        sweep->a.y+=.95f;sweep->b.y+=.95f;sweep->radius=.28f;
        return true;
    } __except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static bool sphere_attack34(void* attack,Sweep34* sweep,u64* owner) {
    __try {
        if(!attack)return false;
        u8* shape=*(u8**)((u8*)attack+8);
        if(!shape||*(void**)shape!=module_base+0x2ef1db0)return false;
        float radius=*(float*)(shape+0x20);
        unsigned short count=*(unsigned short*)(shape+0x3a),offset=*(unsigned short*)(shape+0x3c);
        if(!(radius>=0&&radius<=100)||count<1||count>16||offset<6||offset>4096)return false;
        // Only centered spheres: a local offset would need the previous rotation
        // as well. Unsupported shapes/offset spheres deliberately stay native.
        for(u32 i=0;i<count;++i){
            Vec34 p=*(Vec34*)(shape+0x3a+offset+i*16);
            if(!vector34(p)||p.x<-.0001f||p.x>.0001f||p.y<-.0001f||p.y>.0001f||p.z<-.0001f||p.z>.0001f)return false;
        }
        sweep->a=*(Vec34*)((u8*)attack+0x200);sweep->b=*(Vec34*)((u8*)attack+0x1d0);
        if(!vector34(sweep->a)||!vector34(sweep->b))return false;
        sweep->radius=radius;*owner=*(u64*)((u8*)attack+0x30);return true;
    } __except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static bool flying_bullet34(void* owner) {
    __try {
        if(!owner||*(void**)owner!=module_base+0x2a2aed0)return false;
        u32 index=*(u32*)((u8*)owner+0x4a0);
        const int* states=*(const int**)((u8*)owner+0x498);
        return states&&index<8&&states[index]==2;
    } __except(1){_InterlockedIncrement(&fault_count32);return false;}
}
static u32 prune_contacts34(void* attack) {
    if(!enabled32||!resolve32)return 0;
    u8* begin=0;u8* end=0;u32 count=0;bool drop[512];Sweep34 sphere={};u64 owner=0;
    if(!sphere_attack34(attack,&sphere,&owner))return 0;
    // Call the native resolver normally; do not catch an engine exception.
    if(!flying_bullet34(resolve32(owner)))return 0;
    u32 removed=0;
    __try {
        begin=*(u8**)((u8*)attack+0x238);end=*(u8**)((u8*)attack+0x240);
        u64 first=(u64)begin,last=(u64)end;
        if(!begin||last<first||(last-first)%64||(last-first)/64>512)return 0;
        count=(u32)((last-first)/64);
        for(u32 i=0;i<count;++i){
            Sweep34 mini={};void* target=*(void**)(begin+i*64+0x28);
            drop[i]=false;
            if(mini_player34(target,&mini)){
                _InterlockedIncrement(&mini_checked34);
                drop[i]=separated34(sphere,mini);if(drop[i])++removed;
            }
        }
    } __except(1){_InterlockedIncrement(&fault_count32);return 0;}
    if(!removed)return 0;
    // The engine has joined its contact jobs before this phase. Preserve each
    // surviving native 64-byte record exactly and leave allocation/capacity alone.
    // All reads/decisions finish before the first write; engine memory faults in
    // this commit phase must not be silently swallowed after a partial mutation.
    u32 write=0;
    for(u32 read=0;read<count;++read)if(!drop[read]){
        if(write!=read)memcpy(begin+write*64,begin+read*64,64);
        ++write;
    }
    *(u8**)((u8*)attack+0x240)=begin+write*64;
    for(u32 i=0;i<removed;++i)_InterlockedIncrement(&mini_missed34);
    return removed;
}
#ifdef MINI_CONTACTS35
#include "mini_convex35.h"
#endif
static void prepass_hook34(void* attack){
#ifdef MINI_CONTACTS35
    if(!prune_hull35(attack))prune_contacts34(attack);
#else
    prune_contacts34(attack);
#endif
    native_prepass34(attack);
}
static bool signatures34(){
    return bytes_equal(module_base+0x528e79,PREPASS_CALL34,sizeof(PREPASS_CALL34))&&
        bytes_equal(module_base+0x522c90,PREPASS_ENTRY34,sizeof(PREPASS_ENTRY34))&&
        bytes_equal(module_base+0x1887580,SPHERE_LAYOUT34,sizeof(SPHERE_LAYOUT34))&&
        *(void**)(module_base+0x2ef1dd0)==module_base+0x1884550;
}
static bool install_contacts34(){
    u8* site=module_base+0x528e79;u64 anchor=(u64)site&~65535ULL;u8* relay=0;
    for(u64 delta=65536;delta<0x70000000ULL&&!relay;delta+=65536){
        relay=(u8*)VirtualAlloc((void*)(anchor+delta),4096,0x3000,4);
        if(!relay&&anchor>delta)relay=(u8*)VirtualAlloc((void*)(anchor-delta),4096,0x3000,4);
    }
    if(!relay)return false;
    relay[0]=0xff;relay[1]=0x25;*(u32*)(relay+2)=0;*(void**)(relay+6)=(void*)&prepass_hook34;
    u32 old=0;if(!VirtualProtect(relay,4096,0x20,&old)){VirtualFree(relay,0,0x8000);return false;}
    FlushInstructionCache(GetCurrentProcess(),relay,14);
    i64 rel=(i64)relay-(i64)(site+5);if(rel<-2147483648LL||rel>2147483647LL)return false;
    native_prepass34=(ContactPrepass34)(module_base+0x522c90);
    if(!VirtualProtect(site,5,0x40,&old))return false;
    *(volatile int*)(site+1)=(int)rel;prepass_displacement34=(int)rel;
    u32 ignored=0;VirtualProtect(site,5,old,&ignored);FlushInstructionCache(GetCurrentProcess(),site,5);return true;
}
static bool contacts_intact34(){return *(int*)(module_base+0x528e7a)==prepass_displacement34;}
extern "C" __declspec(dllexport) int CupheadTestSeparated34(const Sweep34* a,const Sweep34* b){return separated34(*a,*b);}
extern "C" __declspec(dllexport) u32 CupheadTestPrune34(void* attack,Resolve32 resolver){resolve32=resolver;return prune_contacts34(attack);}
extern "C" __declspec(dllexport) void CupheadTestPrepass34(void* attack,Resolve32 resolver,ContactPrepass34 fn){resolve32=resolver;native_prepass34=fn;prepass_hook34(attack);}
