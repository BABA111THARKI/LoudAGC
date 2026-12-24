#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3*NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSMutableString *out = [NSMutableString stringWithString:@"--- imo images ---\n"];
        for(uint32_t i=0;i<_dyld_image_count();i++){
            NSString *p = [NSString stringWithUTF8String:_dyld_get_image_name(i)];
            if([p hasPrefix:@"/System"]||[p hasPrefix:@"/usr"]) continue;
            [out appendFormat:@"%@\n", p];
        }
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [out writeToFile:[doc stringByAppendingPathComponent:@"loudagc.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}
