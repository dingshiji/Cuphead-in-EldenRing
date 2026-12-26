// Read-only damage observation. Only the worker publishes a cumulative IPC counter.
#include "energy38_build.h"
extern "C" {WIN int __stdcall MoveFileExW(const wchar_t*,const wchar_t*,u32);}
static void* energy_lock38=0;
static u64 energy_session38=0,energy_owner38=0,energy_total38=0;
static u32 energy_tls38=0xffffffffU;
struct EnergyKey38 {void* bullet;u64 handle,owner;int id,points;};
struct EnergyFrame38 {EnergyFrame38* parent;void* target;int hp;int child_loss;bool hp_valid;};
static int energy_points38(int id) {
    u32 lo=0,hi=sizeof(ENERGY_IDS38)/sizeof(ENERGY_IDS38[0]);
    while(lo<hi){u32 m=lo+(hi-lo)/2;if(ENERGY_IDS38[m][0]<id)lo=m+1;else hi=m;}
    return lo<sizeof(ENERGY_IDS38)/sizeof(ENERGY_IDS38[0])&&ENERGY_IDS38[lo][0]==id?ENERGY_IDS38[lo][1]:0;
}
static bool energy_key38(void* bullet,EnergyKey38* key) {
    __try {
        if(!bullet||*(void**)bullet!=module_base+0x2a2aed0)return false;
        key->id=*(int*)((u8*)bullet+0xdd0);key->points=energy_points38(key->id);
        if(!key->points)return false;
        key->bullet=bullet;key->handle=*(u64*)((u8*)bullet+8);key->owner=*(u64*)((u8*)bullet+0x4c0);
        return (u32)key->handle!=0xffffffffU&&(u32)key->owner!=0xffffffffU;
    } __except(1) {return false;}
}
static bool energy_owner_live38(const EnergyKey38& k,void* target) {
    if(!resolve32)return false;
    void* owner=resolve32(k.owner);int hp=0;
    __try {
        if(!owner||owner==target||!target||*(void**)target==module_base+0x2a81cb0)return false;
    } __except(1) {return false;}
    return player_mode32(k.bullet)&&hp32(owner,&hp)&&hp>0;
}
static void energy_add38(u64 owner,int points) {
    AcquireSRWLockExclusive(&energy_lock38);
    if(energy_owner38!=owner){energy_owner38=owner;energy_total38=0;}
    if(energy_total38<=9007199254740991ULL-(u64)points)energy_total38+=(u64)points;
    ReleaseSRWLockExclusive(&energy_lock38);
}
static bool energy_begin38(EnergyFrame38* f,void* target) {
    if(energy_tls38==0xffffffffU)return false;
    f->parent=(EnergyFrame38*)TlsGetValue(energy_tls38);f->target=target;f->child_loss=0;
    f->hp_valid=hp32(target,&f->hp);
    return TlsSetValue(energy_tls38,f)!=0;
}
static void energy_end38(EnergyFrame38* f,const EnergyKey38* key,bool tracked) {
    int hp=0,loss=0;
    if(f->hp_valid&&hp32(f->target,&hp)&&hp<f->hp)loss=f->hp-hp;
    // A nested explosion may hit this target while its parent's own hit is blocked.
    // Attribute only the residual loss to this callback; propagate full nested loss.
    EnergyFrame38* parent=f->parent;
    for(u32 n=0;parent&&n<64;++n,parent=parent->parent)if(parent->target==f->target){
        parent->child_loss=parent->child_loss>10000000-loss?10000000:parent->child_loss+loss;break;
    }
    TlsSetValue(energy_tls38,f->parent);
    if(tracked&&loss>f->child_loss) {
        EnergyKey38 after={};
        if(energy_key38(key->bullet,&after)&&after.handle==key->handle&&after.id==key->id&&after.owner==key->owner&&
           energy_owner_live38(after,f->target))energy_add38(key->owner,key->points);
    }
}
static void energy_reset38(u64 session) {
    if(energy_tls38==0xffffffffU)energy_tls38=TlsAlloc();
    AcquireSRWLockExclusive(&energy_lock38);
    energy_session38=session;energy_owner38=0;energy_total38=0;
    ReleaseSRWLockExclusive(&energy_lock38);
}
static u32 energy_snapshot38(char* out) {
    u64 session,owner,total;
    AcquireSRWLockExclusive(&energy_lock38);
    session=energy_session38;owner=energy_owner38;total=energy_total38;
    ReleaseSRWLockExclusive(&energy_lock38);
    u32 n=0;const char prefix[]="EN38 ";for(u32 i=0;i<5;++i)out[n++]=prefix[i];
    const char hex[]="0123456789abcdef";
    for(int i=15;i>=0;--i)out[n++]=hex[(session>>(i*4))&15];out[n++]=' ';
    for(int i=15;i>=0;--i)out[n++]=hex[(owner>>(i*4))&15];out[n++]=' ';
    char digits[24];u32 count=0;do{digits[count++]=(char)('0'+total%10);total/=10;}while(total);
    while(count)out[n++]=digits[--count];out[n++]='\n';out[n]=0;return n;
}
static bool energy_publish38(const wchar_t* path,const wchar_t* temp) {
    char bytes[80];u32 size=energy_snapshot38(bytes),written=0;
    HANDLE f=CreateFileW(temp,0x40000000,7,0,2,0x80,0);
    if(f==(HANDLE)-1)return false;
    bool ok=WriteFile(f,bytes,size,&written,0)!=0&&written==size;CloseHandle(f);
    return ok&&MoveFileExW(temp,path,1)!=0;
}
static wchar_t energy_path38[1024],energy_temp38[1024];
static bool energy_init38() {
    u32 n=GetModuleFileNameW(own_module,energy_path38,900);if(!n||n>=900)return false;
    while(n&&energy_path38[n-1]!=L'\\'&&energy_path38[n-1]!=L'/')--n;
    const wchar_t tail[]=L"hit-energy38.txt";
    for(u32 i=0;i<sizeof(tail)/sizeof(wchar_t);++i)energy_path38[n+i]=tail[i];
    u32 len=0;while(energy_path38[len]){energy_temp38[len]=energy_path38[len];++len;}
    const wchar_t suffix[]=L".tmp";for(u32 i=0;i<sizeof(suffix)/sizeof(wchar_t);++i)energy_temp38[len+i]=suffix[i];
    energy_reset38(GetTickCount64()^(u64)own_module);
    return energy_tls38!=0xffffffffU;
}
static void energy_worker38() {
    static char last[80]={};static u64 retry=0;static bool warned=false;
    if(!enabled32||energy_tls38==0xffffffffU||!energy_path38[0]||GetTickCount64()<retry)return;
    char current[80];u32 n=energy_snapshot38(current);bool same=true;
    for(u32 i=0;i<=n;++i)if(current[i]!=last[i]){same=false;break;}
    if(same)return;
    if(energy_publish38(energy_path38,energy_temp38)){
        memcpy(last,current,n+1);if(warned)log("ENERGY38: cumulative hit counter recovered.\r\n");warned=false;
    }else{
        retry=GetTickCount64()+500;
        if(!warned)log("ENERGY38: counter publication failed; accumulated hits retained for retry.\r\n");warned=true;
    }
}
extern "C" __declspec(dllexport) int CupheadTestEnergyPoints38(int id){return energy_points38(id);}
extern "C" __declspec(dllexport) void CupheadTestEnergyReset38(u64 session){energy_reset38(session);}
extern "C" __declspec(dllexport) u32 CupheadTestEnergySnapshot38(char* out){return energy_snapshot38(out);}
extern "C" __declspec(dllexport) int CupheadTestEnergyPublish38(const wchar_t* p,const wchar_t* t){return energy_publish38(p,t);}
