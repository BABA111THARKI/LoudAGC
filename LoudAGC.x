#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <substrate.h>
#import <dlfcn.h>

static void nishan(const char *bat) {
    NSString *rasta = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/loudagc.txt"];
    FILE *f = fopen([rasta UTF8String], "a");
    if (f) { fprintf(f, "%s\n", bat); fclose(f); }
}

static long (*orig_agc1)(void *, long);
static long hook_agc1(void *a, long b) {
    nishan("imo AGC1 band kiya");
    if ((long)a <= 1) return orig_agc1((void *)0, 0);
    return orig_agc1(a, 0);
}

static long (*orig_agc2)(void *, long);
static long hook_agc2(void *a, long b) {
    nishan("imo AGC2 band kiya");
    if ((long)a <= 1) return orig_agc2((void *)0, 0);
    return orig_agc2(a, 0);
}

static long (*orig_mic)(void *, long);
static long hook_mic(void *a, long b) {
    nishan("mic volume pura kiya");
    if ((long)a <= 255) return orig_mic((void *)255, 255);
    return orig_mic(a, 255);
}

static OSStatus (*orig_prop)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, const void *, UInt32);
static OSStatus hook_prop(AudioUnit unit, AudioUnitPropertyID pid, AudioUnitScope scope, AudioUnitElement elem, const void *data, UInt32 size) {
    if (pid == 2100) {
        UInt32 on = 1;
        return orig_prop(unit, pid, scope, elem, &on, sizeof(on));
    }
    if (pid == 2101) {
        UInt32 band = 0;
        return orig_prop(unit, pid, scope, elem, &band, sizeof(band));
    }
    return orig_prop(unit, pid, scope, elem, data, size);
}

%hook AVAudioSession
- (BOOL)setMode:(AVAudioSessionMode)mode error:(NSError **)outError {
    return %orig(AVAudioSessionModeMeasurement, outError);
}
%end

%ctor {
    MSHookFunction((void *)AudioUnitSetProperty, (void *)hook_prop, (void **)&orig_prop);
    void *h = dlopen("@executable_path/Frameworks/MediaSDK.framework/MediaSDK", RTLD_NOW);
    if (h) {
        void *f1 = dlsym(h, "yymedia_enable_agc");
        if (f1) MSHookFunction(f1, (void *)hook_agc1, (void **)&orig_agc1);
        void *f2 = dlsym(h, "yymediasdk_enable_agc");
        if (f2) MSHookFunction(f2, (void *)hook_agc2, (void **)&orig_agc2);
        void *f3 = dlsym(h, "yymedia_set_mic_volume");
        if (f3) MSHookFunction(f3, (void *)hook_mic, (void **)&orig_mic);
        nishan("imo MediaSDK mil gaya");
    }
}
