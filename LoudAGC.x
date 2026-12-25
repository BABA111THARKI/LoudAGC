#import <Foundation/Foundation.h>
#import <AudioToolbox/AudioToolbox.h>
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
static int delayBuf[48000];
static int delayPos = 0;
static float bassState = 0;
static float env = 0;
static volatile int hits;
static OSStatus (*o_render)(AudioUnit, AudioUnitRenderActionFlags*, const AudioTimeStamp*, UInt32, UInt32, AudioBufferList*);
static OSStatus my_render(AudioUnit unit, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus, UInt32 frames, AudioBufferList *io) {
    OSStatus r = o_render(unit, flags, ts, bus, frames, io);
    if (r == noErr && bus == 1 && io) {
        if (++hits == 50) writeDoc(@"hit_mic.txt");
        for (UInt32 b = 0; b < io->mNumberBuffers; b++) {
            int16_t *s = (int16_t*)io->mBuffers[b].mData;
            int n = io->mBuffers[b].mDataByteSize / 2;
            if (s) for (int i = 0; i < n; i++) {
                env = fmaxf(fabsf(s[i]), env * 0.9995f);
                bassState += 0.03f * (s[i] - bassState);
                int readPos = (delayPos - 5760 + 48000) % 48000;
                int mixed = s[i] / 3 + (int)(bassState * 10) + delayBuf[readPos] / 2;
                delayBuf[delayPos] = env > 250 ? mixed : 0;
                delayPos = (delayPos + 1) % 48000;
                s[i] = env > 250 ? (mixed > 0 ? 32767 : -32767) : 0;
            }
        }
    }
    return r;
}
%ctor {
    void *p = dlsym(RTLD_DEFAULT, "AudioUnitRender");
    if (p) MSHookFunction(p, (void*)my_render, (void**)&o_render);
}
