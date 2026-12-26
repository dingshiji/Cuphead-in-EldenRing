// Diagnostic-only first-chance observer. Never consumes, repairs or resumes an exception.
// Kept separate from gameplay behavior; records addresses/registers in the local runtime log.
extern "C" {
WIN void* __stdcall AddVectoredExceptionHandler(u32,long(__stdcall*)(void*));
WIN u32 __stdcall RemoveVectoredExceptionHandler(void*);
WIN u32 __stdcall GetCurrentThreadId();
WIN u64 __stdcall GetTickCount64();
long _InterlockedCompareExchange(volatile long*,long,long);
long _InterlockedExchange(volatile long*,long);
}
#pragma intrinsic(_InterlockedCompareExchange,_InterlockedExchange)
struct FaultRecord42 {u32 code,flags;void* nested;void* address;u32 count,padding;u64 info[15];};
struct FaultPointers42 {FaultRecord42* record;const u8* context;};
static_assert(sizeof(FaultRecord42)==152,"Win64 EXCEPTION_RECORD");
struct FaultSnapshot42 {u32 code,flags,count,tid;u64 address,info[3],registers[17],stack[24];u32 stack_count;};
static void* fault_handler42=0;
static HANDLE fault_file42=(HANDLE)-1;
static volatile long fault_busy42=0;
static u64 fault_sites42[64]={};
static u32 fault_records42=0;
static bool fault_snapshot42(void* raw,FaultSnapshot42* s) {
    __try {
        const FaultPointers42* p=(const FaultPointers42*)raw;
        if(!p||!p->record||!p->context||p->record->code!=0xc0000005U)return false;
        const FaultRecord42* r=p->record;
        if(r->count>15)return false;
        s->code=r->code;s->flags=r->flags;s->count=r->count;s->tid=GetCurrentThreadId();
        s->address=(u64)r->address;
        for(u32 i=0;i<3;++i)s->info[i]=i<r->count?r->info[i]:0;
        // AMD64 CONTEXT: integer register block RAX..R15 at 0x78; RIP at 0xf8.
        for(u32 i=0;i<17;++i)s->registers[i]=*(const u64*)(p->context+120+i*8);
    } __except(1) {return false;}
    s->stack_count=0;
    __try {
        const u64* stack=(const u64*)s->registers[4];
        for(u32 i=0;i<24;++i){s->stack[i]=stack[i];s->stack_count=i+1;}
    } __except(1) {} // Stack failure must never replace the original exception.
    return true;
}
struct FaultText42 {char* p;u32 n,size;};
static void fault_text42(FaultText42* w,const char* text) {
    while(*text&&w->n+1<w->size)w->p[w->n++]=*text++;
}
static void fault_hex42(FaultText42* w,u64 value) {
    const char digits[]="0123456789abcdef";fault_text42(w,"0x");
    for(int shift=60;shift>=0;shift-=4)if(w->n+1<w->size)w->p[w->n++]=digits[(value>>shift)&15];
}
static u32 fault_format42(const FaultSnapshot42& s,char* out,u32 size) {
    if(!out||size<2)return 0;
    FaultText42 w={out,0,size};
    fault_text42(&w,"FAULT42 FIRST_CHANCE_ONLY tid=");fault_hex42(&w,s.tid);
    fault_text42(&w," code=");fault_hex42(&w,s.code);
    fault_text42(&w," flags=");fault_hex42(&w,s.flags);
    fault_text42(&w," at=");fault_hex42(&w,s.address);
    fault_text42(&w," operation=");fault_hex42(&w,s.info[0]);
    fault_text42(&w," inaccessible=");fault_hex42(&w,s.info[1]);
    fault_text42(&w," game_base=");fault_hex42(&w,(u64)module_base);
    if(s.address>=(u64)module_base&&s.address-(u64)module_base<PINNED_IMAGE_SIZE){
        fault_text42(&w," game_rva=");fault_hex42(&w,s.address-(u64)module_base);
    }
    fault_text42(&w," helper_base=");fault_hex42(&w,(u64)own_module);
    const char* names[17]={" RAX="," RCX="," RDX="," RBX="," RSP="," RBP="," RSI="," RDI=",
        " R8="," R9="," R10="," R11="," R12="," R13="," R14="," R15="," RIP="};
    for(u32 i=0;i<17;++i){fault_text42(&w,names[i]);fault_hex42(&w,s.registers[i]);}
    fault_text42(&w," STACK_VALUES_NOT_UNWIND=");
    for(u32 i=0;i<s.stack_count&&i<24;++i){fault_hex42(&w,s.stack[i]);fault_text42(&w,",");}
    fault_text42(&w,"\r\n");out[w.n]=0;return w.n;
}
static long __stdcall fault_observer42(void* raw) {
    // A second exception inside reporting, or another simultaneous reporting thread, is ignored.
    if(_InterlockedCompareExchange(&fault_busy42,1,0)!=0)return 0;
    __try {
        FaultSnapshot42 s={};
        if(fault_snapshot42(raw,&s)&&fault_records42<64){
            bool seen=false;for(u32 i=0;i<fault_records42;++i)if(fault_sites42[i]==s.address)seen=true;
            if(!seen){
                fault_sites42[fault_records42++]=s.address;
                char text[2048];u32 n=fault_format42(s,text,sizeof(text)),written=0;
                if(fault_file42!=(HANDLE)-1)WriteFile(fault_file42,text,n,&written,0);
            }
        }
    } __finally {_InterlockedExchange(&fault_busy42,0);}
    return 0; // EXCEPTION_CONTINUE_SEARCH; the original handlers/debugger decide the outcome.
}
static bool init_fault_trace42() {
    if(fault_handler42)return true;
    wchar_t path[1024];u32 n=GetModuleFileNameW(own_module,path,900);
    if(!n||n>=900)return false;
    while(n&&path[n-1]!=L'\\'&&path[n-1]!=L'/')--n;
    const wchar_t tail[]=L"cuphead-fault42.log";
    for(u32 i=0;i<sizeof(tail)/sizeof(wchar_t);++i)path[n+i]=tail[i];
    // Open before registering: exception-time logging does not call loader/path APIs.
    fault_file42=CreateFileW(path,4,3,0,4,0x80,0);
    if(fault_file42==(HANDLE)-1)return false;
    char text[160];FaultText42 w={text,0,sizeof(text)};
    fault_text42(&w,"TRACE42 new diagnostic session tick=");fault_hex42(&w,GetTickCount64());
    fault_text42(&w," game_base=");fault_hex42(&w,(u64)module_base);fault_text42(&w,"\r\n");
    u32 written=0;WriteFile(fault_file42,text,w.n,&written,0);
    fault_handler42=AddVectoredExceptionHandler(1,fault_observer42);
    if(!fault_handler42){CloseHandle(fault_file42);fault_file42=(HANDLE)-1;}
    return fault_handler42!=0;
}
static int remove_fault_trace42(){
    if(!fault_handler42)return 0;u32 result=RemoveVectoredExceptionHandler(fault_handler42);
    if(result){
        fault_handler42=0;
        if(!fault_busy42&&fault_file42!=(HANDLE)-1){CloseHandle(fault_file42);fault_file42=(HANDLE)-1;}
    }
    return result?1:0;
}
extern "C" __declspec(dllexport) int CupheadTestFaultInstall42(){return init_fault_trace42()?1:0;}
extern "C" __declspec(dllexport) int CupheadTestFaultRemove42(){
    return remove_fault_trace42();
}
extern "C" __declspec(dllexport) u32 CupheadTestFaultFormat42(void* raw,char* out,u32 size){
    FaultSnapshot42 s={};return fault_snapshot42(raw,&s)?fault_format42(s,out,size):0;
}
