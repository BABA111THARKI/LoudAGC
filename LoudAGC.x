#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <stdio.h>

static void nishan(NSString *bat) {
    FILE *f = fopen("/var/mobile/Documents/loudagc.txt", "a");
    if (f) { fprintf(f, "%s\n", [bat UTF8String]); fclose(f); }
    NSString *rasta = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/loudagc.txt"];
    f = fopen([rasta UTF8String], "a");
    if (f) { fprintf(f, "%s\n", [bat UTF8String]); fclose(f); }
}

%hook YFAudioEngine
- (void)setEnableAGC:(BOOL)on {
    nishan(@"AGC band kiya");
    %orig(NO);
}
%end

%ctor {
    nishan([NSString stringWithFormat:@"tweak ghus gaya: %@", [[NSBundle mainBundle] bundleIdentifier]]);
    if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"imoimiphone"]) return;
    void *h = dlopen("@executable_path/Frameworks/MediaSDK.framework/MediaSDK", RTLD_NOW);
    if (h) {
        nishan(@"MediaSDK mil gaya");
        %init;
    } else {
        nishan(@"MediaSDK nahi mila");
    }
}
