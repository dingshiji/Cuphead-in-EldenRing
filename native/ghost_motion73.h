// Pure bounded pursuit/orbit math, also compiled by the offline native tests.
// Position is never teleported: native bullet flight consumes this velocity.
struct GhostVector73 { float x,y,z; };
static bool ghost_finite73(float x) {return x>-1000000.0f&&x<1000000.0f;}
static float ghost_sin73(float x) {
    const float pi=3.14159265358979323846f,tau=6.28318530717958647692f;
    while(x>pi)x-=tau;while(x<-pi)x+=tau;
    // Seventh order, with symmetry into [-pi/2,pi/2].
    if(x>pi*.5f)x=pi-x;else if(x<-pi*.5f)x=-pi-x;
    float q=x*x;return x*(1.0f+q*(-1.0f/6.0f+q*(1.0f/120.0f-q/5040.0f)));
}
static float ghost_root73(float x) {
    if(x<=0)return 0;float y=x>1?x:1;
    for(int n=0;n<20;++n)y=.5f*(y+x/y);
    return y;
}
static bool ghost_motion73(float age,float dt,const GhostVector73& position,
                           const GhostVector73* target,GhostVector73* velocity) {
    velocity->x=velocity->y=velocity->z=0;
    if(!(dt>0&&dt<=.1f&&age>=0&&age<=8.3f)||
       !ghost_finite73(position.x)||!ghost_finite73(position.y)||!ghost_finite73(position.z))return false;
    // Hold the heart at its emission point while the ghost body forms.
    if(age<1.1f||age>=8.2f||!target)return true;
    if(!ghost_finite73(target->x)||!ghost_finite73(target->y)||!ghost_finite73(target->z))return false;
    float phase=(age-1.1f)*5.0f;
    GhostVector73 desired={target->x+.85f*ghost_sin73(phase+1.57079632679f),
                           target->y+1.05f*ghost_sin73(phase),
                           target->z+.55f*ghost_sin73(phase*2.0f)};
    GhostVector73 delta={desired.x-position.x,desired.y-position.y,desired.z-position.z};
    float length=ghost_root73(delta.x*delta.x+delta.y*delta.y+delta.z*delta.z);
    float scale=1.0f/dt;
    if(length*scale>25.0f)scale=25.0f/length;
    velocity->x=delta.x*scale;velocity->y=delta.y*scale;velocity->z=delta.z*scale;
    return true;
}
