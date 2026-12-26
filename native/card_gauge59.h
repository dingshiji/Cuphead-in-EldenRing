// Reuse the existing validated local-player physics callback. No new hook.
// Only current FP is written; HP, max FP, inventory and saves are never written.
#include "gauge59_build.h"
static int gauge_percent59(void* owner) {
    if(!memory54(owner,0x198))return -1;
    u8* effect=pointer54((u8*)owner+0x178);if(!effect)return -1;
    u8* node=pointer54(effect+8);bool mode=false;int percent=-1;u32 count=0;
    for(u32 i=0;node&&i<512;++i) {
        if(!memory54(node,0x38))return -1;
        int id=*(int*)(node+8);
        if(id==9900000)mode=true;
        if(id>=9907000&&id<=9907099){percent=id-9907000;++count;}
        // Reject broken links, rather than interpreting one as the list end.
        u8* next=*(u8**)(node+0x30);
        if(next&&(next==node||((u64)next&7)||!memory54(next,0x38)))return -1;
        node=next;
    }
    return node||!mode||count!=1?-1:percent;
}
static int gauge_apply59(void* owner) {
    int percent=gauge_percent59(owner);if(percent<0)return 0;
    u8* modules=pointer54((u8*)owner+0x190);if(!modules)return -1;
    u8* data=pointer54(modules);if(!data||!memory54(data,0x158))return -2;
    if(*(void**)(data+8)!=owner)return -3;
    int hp=*(int*)(data+0x138),maxhp=*(int*)(data+0x13c);
    int fp=*(int*)(data+0x148),maxfp=*(int*)(data+0x14c);
    if(hp<=0||maxhp<hp||maxhp>100000||maxfp<1||maxfp>10000||fp<0||fp>maxfp)return -4;
    if(!memory54(data+0x148,4,true))return -5;
    int wanted=(maxfp*percent+50)/100;
    // 99% is still a partial card, even when the native max FP is small.
    if(wanted>=maxfp)wanted=maxfp-1;
    if(fp==wanted)return 1;
    *(volatile int*)(data+0x148)=wanted;
    return 2;
}
static void gauge_tick59(void* owner) {
    if(!gauge_runtime59)return;
    static int verified=0;
    if(!verified) {
        bool ok=bytes_equal(module_base+0x1d40730,GAUGE_FP_GET59,7)&&
                bytes_equal(module_base+0x1d40740,GAUGE_MAXFP_GET59,7);
        verified=ok?1:-1;
        log(ok?"GAUGE59: native FP accessors verified; partial-card display enabled.\r\n":
               "GAUGE59: FP accessor mismatch; display writes disabled.\r\n");
    }
    if(verified!=1)return;
    __try{gauge_apply59(owner);}__except(1){}
}
extern "C" __declspec(dllexport) int CupheadTestGauge59(void* owner) {
    __try{return gauge_apply59(owner);}__except(1){return -100;}
}
