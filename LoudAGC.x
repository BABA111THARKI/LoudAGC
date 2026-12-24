#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <stdio.h>

static void nishan(const char *bat) {
    NSString *rasta = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/loudagc.txt"];
    FILE *f = fopen([rasta UTF8String], "a");
    if (f) { fprintf(f, "%s\n", bat); fclose(f); }
}

%hook YFAudioEngine
- (void)setEnableAGC:(BOOL)on {
    nishan("AGC band kiya");
    %orig(NO);
}
%end

%ctor {
    if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"imoimiphone"]) return;
    nishan("tweak ghus gaya");
    void *h = dlopen("@executable_path/Frameworks/MediaSDK.framework/MediaSDK", RTLD_NOW);
    if (h) {
        nishan("MediaSDK mil gaya");
        %init;
    } else {
        nishan("MediaSDK nahi mila");
    }
}
