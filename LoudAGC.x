#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <substrate.h>
#import <dlfcn.h>
#import <stdint.h>
#import <math.h>

@interface YFAudioEngine : NSObject
- (void)setEnableAGC:(BOOL)on;
@end

static float bassState = 0;
static float env = 0;
static float compState = 1;
static float prevMid = 0;
static volatile int bolRaha = 0;
static OSStatus (*o_render)(AudioUnit, AudioUnitRenderActionFlags*, const AudioTimeStamp*, UInt32, UInt32, AudioBufferList*);
static OSStatus (*o_setprop)(AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement, const void*, UInt32);
static OSStatus my_setprop(AudioUnit unit, AudioUnitPropertyID prop, AudioUnitScope scope, AudioUnitElement elem, const void *data, UInt32 size) {
    if (prop == 2100) {
        UInt32 on = 1;
        return o_setprop(unit, prop, scope, elem, &on, sizeof(on));
    }
    if (prop == 2101) {
        UInt32 off = 0;
        return o_setprop(unit, prop, scope, elem, &off, sizeof(off));
    }
    return o_setprop(unit, prop, scope, elem, data, size);
}
static OSStatus my_render(AudioUnit unit, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus, UInt32 frames, AudioBufferList *io) {
    OSStatus r = o_render(unit, flags, ts, bus, frames, io);
    if (r == noErr && io) {
        if (bus == 1) {
            for (UInt32 b = 0; b < io->mNumberBuffers; b++) {
                int16_t *s = (int16_t*)io->mBuffers[b].mData;
                int n = io->mBuffers[b].mDataByteSize / 2;
                if (s) for (int i = 0; i < n; i++) {
                    env = fmaxf(fabsf((float)s[i]), env * 0.999f);
                    if (env > 150) bolRaha = 48000;
                    float in = s[i] / 32768.0f;
                    bassState += 0.08f * (in - bassState);
                    float mid = in - bassState;
                    float presence = mid - prevMid;
                    prevMid = mid;
                    float level = env / 32768.0f;
                    float comp = level > 0.0005f ? fminf(1.0f / level, 500.0f) : 1.0f;
                    compState += 0.05f * (comp - compState);
                    float mixed = mid * compState * 5.0f + bassState * compState * 1.0f + presence * compState * 40.0f;
                    float out = tanhf(mixed * 20.0f);
                    s[i] = (int16_t)(out * 32767);
                }
            }
        } else if (bus == 0) {
            float dabao = bolRaha > 0 ? 0.05f : 0.5f;
            if (bolRaha > 0) bolRaha -= frames;
            for (UInt32 b = 0; b < io->mNumberBuffers; b++) {
                int16_t *s = (int16_t*)io->mBuffers[b].mData;
                int n = io->mBuffers[b].mDataByteSize / 2;
                if (s) for (int i = 0; i < n; i++) s[i] = (int16_t)(s[i] * dabao);
            }
        }
    }
    return r;
}

%group Imo
%hook YFAudioEngine
- (void)setEnableAGC:(BOOL)on {
    %orig(NO);
}
%end
%end

%ctor {
    if (@available(iOS 15.0, *)) {
        void *p = dlsym(RTLD_DEFAULT, "AudioUnitRender");
        if (p) MSHookFunction(p, (void*)my_render, (void**)&o_render);
        void *q = dlsym(RTLD_DEFAULT, "AudioUnitSetProperty");
        if (q) MSHookFunction(q, (void*)my_setprop, (void**)&o_setprop);
        if ([[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"imoimiphone"]) {
            void *h = dlopen("@executable_path/Frameworks/MediaSDK.framework/MediaSDK", RTLD_NOW);
            if (h) %init(Imo);
        }
    }
}
