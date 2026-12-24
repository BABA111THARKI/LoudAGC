#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <substrate.h>
#import <dlfcn.h>
#import <stdint.h>
#import <math.h>

static volatile int opusHits = 0;
static NSMutableString *logStr;
static void writeDoc(NSString *name, NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [text writeToFile:[doc stringByAppendingPathComponent:name] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}
static const int16_t* loud(const int16_t *pcm, int frameSize) {
    static int16_t buf[11520];
    int total = frameSize * 2; if (total > 11520) total = 11520;
    for (int i = 0; i < total; i++) buf[i] = (int16_t)(tanhf(pcm[i] / 32767.0f * 20) * 32767);
    return buf;
}
typedef int32_t (*EncFn)(void*, const int16_t*, int, unsigned char*, int32_t);
static EncFn origs[8];
#define SLOT(n) static int32_t my_enc##n(void*e,const int16_t*p,int f,unsigned char*d,int32_t m){ if(++opusHits==50) writeDoc(@"opus_hit.txt",@"opus chala"); return origs[n](e,loud(p,f),f,d,m); }
SLOT(0) SLOT(1) SLOT(2) SLOT(3) SLOT(4) SLOT(5) SLOT(6) SLOT(7)
static EncFn hooks[8] = {my_enc0,my_enc1,my_enc2,my_enc3,my_enc4,my_enc5,my_enc6,my_enc7};
static int slot = 0;

static void hookImage(const struct mach_header *mh, intptr_t slide) {
    Dl_info info;
    if (!dladdr(mh, &info) || !info.dli_fname) return;
    NSString *path = [NSString stringWithUTF8String:info.dli_fname];
    if (![path containsString:@"/app.app/"]) return;
    MSImageRef img = MSGetImageByName(info.dli_fname);
    if (!img || slot >= 8) return;
    void *p = MSFindSymbol(img, "_opus_encode");
    if (!p) p = MSFindSymbol(img, "_opus_custom_encode");
    if (!p) return;
    MSHookFunction(p, (void*)hooks[slot], (void**)&origs[slot]);
    slot++;
    [logStr appendFormat:@"%@\n", path];
    writeDoc(@"hook_hit.txt", [logStr copy]);
}

%ctor {
    logStr = [NSMutableString string];
    writeDoc(@"ctor_hit.txt", @"tweak ghusa");
    _dyld_register_func_for_add_image(hookImage);
}
