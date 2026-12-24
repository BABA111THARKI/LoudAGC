#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <substrate.h>
#import <dlfcn.h>
#import <string.h>
#import <stdint.h>
#import <math.h>

static volatile int opusHits = 0;
static void writeDoc(NSString *name, NSString *text) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [text writeToFile:[doc stringByAppendingPathComponent:name] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}

static int32_t (*orig_opus_encode)(void*, const int16_t*, int, unsigned char*, int32_t);
static int32_t my_opus_encode(void *enc, const int16_t *pcm, int frameSize, unsigned char *data, int32_t maxBytes) {
    if (++opusHits == 50) writeDoc(@"opus_hit.txt", @"opus chala");
    static int16_t buf[11520];
    int total = frameSize * 2;
    if (total > 11520) total = 11520;
    for (int i = 0; i < total; i++)
        buf[i] = (int16_t)(tanhf(pcm[i] / 32767.0f * 20) * 32767);
    return orig_opus_encode(enc, buf, frameSize, data, maxBytes);
}

static int32_t (*orig_opus_encode_float)(void*, const float*, int, unsigned char*, int32_t);
static int32_t my_opus_encode_float(void *enc, const float *pcm, int frameSize, unsigned char *data, int32_t maxBytes) {
    if (++opusHits == 50) writeDoc(@"opus_hit.txt", @"opus float chala");
    static float buf[11520];
    int total = frameSize * 2;
    if (total > 11520) total = 11520;
    for (int i = 0; i < total; i++) buf[i] = tanhf(pcm[i] * 20);
    return orig_opus_encode_float(enc, buf, frameSize, data, maxBytes);
}

static void hookImage(const struct mach_header *mh, intptr_t slide) {
    Dl_info info;
    if (!dladdr(mh, &info) || !info.dli_fname) return;
    NSString *path = [NSString stringWithUTF8String:info.dli_fname];
    if (![path containsString:@"MediaSDK"] && ![path containsString:@"audiotools"] && ![path containsString:@"app.app/app"]) return;
    MSImageRef img = MSGetImageByName(info.dli_fname);
    if (!img) return;
    void *p;
    if (!orig_opus_encode && (p = MSFindSymbol(img, "_opus_encode"))) {
        MSHookFunction(p, (void*)my_opus_encode, (void**)&orig_opus_encode);
        writeDoc(@"hook_hit.txt", path);
    }
    if (!orig_opus_encode_float && (p = MSFindSymbol(img, "_opus_encode_float")))
        MSHookFunction(p, (void*)my_opus_encode_float, (void**)&orig_opus_encode_float);
}

%ctor {
    writeDoc(@"ctor_hit.txt", @"tweak ghusa");
    _dyld_register_func_for_add_image(hookImage);
}
