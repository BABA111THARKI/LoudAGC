#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>

static BOOL has(NSString *s, NSArray *words){
    NSString *l = s.lowercaseString;
    for(NSString *w in words) if([l containsString:w]) return YES;
    return NO;
}

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3*NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSMutableString *out = [NSMutableString stringWithString:@"--- images ---\n"];
        for(uint32_t i=0;i<_dyld_image_count();i++)
            [out appendFormat:@"%s\n", _dyld_get_image_name(i)];

        NSArray *words = @[@"engine",@"rtc",@"agora",@"bigo",@"webrtc",@"audio",@"volume",@"mic",@"record",@"publish",@"stream",@"voice"];
        int n = objc_getClassList(NULL,0);
        Class _cls = (Class _)malloc(sizeof(Class)*n);`
        objc_getClassList(cls,n);
        [out appendString:@"\n--- classes ---\n"];
        for(int i=0;i<n;i++){
            NSString *name = NSStringFromClass(cls[i]);
            if(!has(name, words)) continue;
            if([name hasPrefix:@"NS"]||[name hasPrefix:@"UI"]||[name hasPrefix:@"_"]) continue;
            [out appendFormat:@"\nCLASS: %@\n", name];
            unsigned int mc=0;
            Method *ms = class_copyMethodList(cls[i], &mc);
            for(unsigned int j=0;j<mc;j++)
                [out appendFormat:@"  - %@\n", NSStringFromSelector(method_getName(ms[j]))];
            free(ms);
        }
        free(cls);
        [out writeToFile:@"/var/mobile/loudagc.txt" atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}
