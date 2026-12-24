#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <substrate.h>
#import <dlfcn.h>

static void nishan(const char *bat) {
    FILE *f = fopen("/var/mobile/Library/Caches/loudagc.txt", "a");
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

%hookf(OSStatus, AudioUnitSetProperty, AudioUnit inUnit, AudioUnitPropertyID inID, AudioUnitScope inScope, AudioUnitElement inElement, const void *inData, UInt32 inDataSize) {
    if (inID == 2100) {
        UInt32 on = 1;
        return %orig(inUnit, inID, inScope, inElement, &on, sizeof(on));
    }
    if (inID == 2101) {
        UInt32 band = 0;
        return %orig(inUnit, inID, inScope, inElement, &band, sizeof(band));
