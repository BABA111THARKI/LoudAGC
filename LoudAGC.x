#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <substrate.h>
#import <dlfcn.h>
#import <string.h>
#import <stdint.h>
#import <math.h>

static int16_t clamp16(int32_t v){ if(v>32767)return 32767; if(v<-32768)return -32768; return v; }
static volatile int agcHits = 0;

static int (*orig_AgcProcess)(void*, const int16_t* const*, size_t, size_t, int16_t* const*, int32_t, int32_t*, int16_t, uint8_t*);
static int my_AgcProcess(void *agc, const int16_t* const* in, size_t bands, size_t samples, int16_t* const* out, int32_t inLevel, int32_t *outLevel, int16_t echo, uint8_t *sat) {
    if (++agcHits == 50) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
            [@"agc chala" writeToFile:[doc stringByAppendingPathComponent:@"agc_hit.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        });
    }
    for (size_t b = 0; b < bands; b++)
        for (size_t i = 0; i < samples; i++)
            out[b][i] = clamp16((int32_t)(tanhf(in[b][i] / 32767.0f * 20) * 32767));
    if (outLevel) *outLevel = inLevel;
    if (sat) *sat = 0;
    return 0;
}

static int (*orig_NsProcess)(void*, const int16_t* const*, size_t, int16_t* const*);
static int my_NsProcess(void *ns, const int16_t* const* in, size_t bands, int16_t* const* out) {
    for (size_t b = 0; b < bands; b++) memcpy(out[b], in[b], 160 * sizeof(int16_t));
    return 0;
}

static int (*orig_EnableAgc)(int);
static int my_EnableAgc(int v) { return orig_EnableAgc(0); }
static int (*orig_EnableAgc2)(int);
static int my_EnableAgc2(int v) { return orig_EnableAgc2(0); }

static void hookImage(const struct mach_header *mh, intptr_t slide) {
    Dl_info info;
    if (!dladdr(mh, &info) || !info.dli_fname) return;
    NSString *path = [NSString stringWithUTF8String:info.dli_fname];
    if (![path containsString:@"MediaSDK"] && ![path containsString:@"audiotools"]) return;
    MSImageRef img = MSGetImageByName(info.dli_fname);
    if (!img) return;
    void *p;
    if (!orig_AgcProcess && (p = MSFindSymbol(img, "_WebRtcAgc_Process")))
        MSHookFunction(p, (void*)my_AgcProcess, (void**)&orig_AgcProcess);
    if (!orig_NsProcess && (p = MSFindSymbol(img, "_WebRtcNs_Process")))
        MSHookFunction(p, (void*)my_NsProcess, (void**)&orig_NsProcess);
    if (!orig_EnableAgc && (p = MSFindSymbol(img, "_yymediasdk_enable_agc")))
        MSHookFunction(p, (void*)my_EnableAgc, (void**)&orig_EnableAgc);
    if (!orig_EnableAgc2 && (p = MSFindSymbol(img, "_yymedia_enable_agc")))
        MSHookFunction(p, (void*)my_EnableAgc2, (void**)&orig_EnableAgc2);
}

%ctor {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [@"tweak ghusa" writeToFile:[doc stringByAppendingPathComponent:@"ctor_hit.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
    _dyld_register_func_for_add_image(hookImage);
}
