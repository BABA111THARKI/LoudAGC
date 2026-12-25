#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <substrate.h>
#import <dlfcn.h>
#import <stdint.h>
#import <math.h>

static float bassState = 0;
static float env = 0;
static OSStatus (*o_render)(AudioUnit, AudioUnitRenderActionFlags*, const AudioTimeStamp*, UInt32, UInt32, AudioBufferList*);
static OSStatus my_render(AudioUnit unit, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus, UInt32 frames, AudioBufferList *io) {
    OSStatus r = o_render(unit, flags, ts, bus, frames, io);
    if (r == noErr && bus == 1 && io) {
        for (UInt32 b = 0; b < io->mNumberBuffers; b++) {
            int16_t *s = (int16_t*)io->mBuffers[b].mData;
            int n = io->mBuffers[b].mDataByteSize / 2;
            if (s) for (int i = 0; i < n; i++) {
                env = fmaxf(fabsf((float)s[i]), env * 0.9995f);
                float in = s[i] / 32768.0f;
                bassState += 0.05f * (in - bassState);
                float mid = in - bassState;
                float mixed = mid * 200.0f + in * 100.0f;
                s[i] = env > 30 ? (mixed > 0 ? 32767 : -32767) : 0;
            }
        }
    }
    return r;
}

%hook YFAudioEngine
- (void)setEnableAGC:(BOOL)on {
    %orig(NO);
}
%end

%ctor {
    void *p = dlsym(RTLD_DEFAULT, "AudioUnitRender");
    if (p) MSHookFunction(p, (void*)my_render, (void**)&o_render);
    if ([[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"imoimiphone"]) {
        void *h = dlopen("@executable_path/Frameworks/MediaSDK.framework/MediaSDK", RTLD_NOW);
        if (h) %init;
    }
}
}
%ctor {
    void *p = dlsym(RTLD_DEFAULT, "AudioUnitRender");
    if (p) MSHookFunction(p, (void*)my_render, (void**)&o_render);
}
