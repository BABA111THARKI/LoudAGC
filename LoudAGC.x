#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <substrate.h>
#import <dlfcn.h>
#import <stdint.h>
#import <math.h>

static void writeDoc(NSString *name) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [@"chala" writeToFile:[doc stringByAppendingPathComponent:name] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}
static volatile int h1,h2,h3,h4;
static int32_t (*o_float)(void*,const float*,int,unsigned char*,int32_t);
static int32_t my_float(void*e,const float*p,int f,unsigned char*d,int32_t m){
    if(++h1==50) writeDoc(@"hit_float.txt");
    static float buf[11520]; int t=f*2; if(t>11520)t=11520;
    for(int i=0;i<t;i++) buf[i]=tanhf(p[i]*20);
    return o_float(e,buf,f,d,m);
}
static int32_t (*o_ms)(void*,const int16_t*,int,unsigned char*,int32_t);
static int32_t my_ms(void*e,const int16_t*p,int f,unsigned char*d,int32_t m){
    if(++h2==50) writeDoc(@"hit_ms.txt");
    static int16_t buf[11520]; int t=f*2; if(t>11520)t=11520;
    for(int i=0;i<t;i++) buf[i]=(int16_t)(tanhf(p[i]/32767.0f*20)*32767);
    return o_ms(e,buf,f,d,m);
}
static int32_t (*o_msf)(void*,const float*,int,unsigned char*,int32_t);
static int32_t my_msf(void*e,const float*p,int f,unsigned char*d,int32_t m){
    if(++h3==50) writeDoc(@"hit_msf.txt");
    static float buf[11520]; int t=f*2; if(t>11520)t=11520;
    for(int i=0;i<t;i++) buf[i]=tanhf(p[i]*20);
    return o_msf(e,buf,f,d,m);
}
static int (*o_ns)(void*,int16_t* const*,size_t,int16_t* const*);
static int my_ns(void*h,int16_t* const*in,size_t bands,int16_t* const*out){
    if(++h4==50) writeDoc(@"hit_ns.txt");
    int r=o_ns(h,in,bands,out);
    for(size_t b=0;b<bands;b++) for(int i=0;i<160;i++)
        out[b][i]=(int16_t)(tanhf(out[b][i]/32767.0f*20)*32767);
    return r;
}

static void hookImage(const struct mach_header *mh, intptr_t slide) {
    Dl_info info; if(!dladdr(mh,&info)||!info.dli_fname) return;
    NSString *path=[NSString stringWithUTF8String:info.dli_fname];
    if(![path containsString:@"/app.app/"]) return;
    MSImageRef img=MSGetImageByName(info.dli_fname); if(!img) return;
    void *p;
    if(!o_float && (p=MSFindSymbol(img,"_opus_encode_float"))) MSHookFunction(p,(void*)my_float,(void**)&o_float);
    if(!o_ms && (p=MSFindSymbol(img,"_opus_multistream_encode"))) MSHookFunction(p,(void*)my_ms,(void**)&o_ms);
    if(!o_msf && (p=MSFindSymbol(img,"_opus_multistream_encode_float"))) MSHookFunction(p,(void*)my_msf,(void**)&o_msf);
    if(!o_ns && (p=MSFindSymbol(img,"_WebRtcNs_Process"))) MSHookFunction(p,(void*)my_ns,(void**)&o_ns);
}
%ctor { _dyld_register_func_for_add_image(hookImage); }
