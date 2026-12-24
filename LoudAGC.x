#import <Foundation/Foundation.h>
#import <objc/runtime.h>

static void likho(NSString *s) {
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *path = [dir stringByAppendingPathComponent:@"loudagc.txt"];
    NSFileHandle *h = [NSFileHandle fileHandleForWritingAtPath:path];
    if (!h) {
        [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
        h = [NSFileHandle fileHandleForWritingAtPath:path];
    }
    [h seekToEndOfFile];
    [h writeData:[[s stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding]];
    [h closeFile];
}

%ctor {
    if (![[[NSBundle mainBundle] bundleIdentifier] isEqualToString:@"imoimiphone"]) return;
    likho(@"--- imo khula ---");
    unsigned int count = 0;
    Class *classes = objc_copyClassList(&count);
    for (unsigned int i = 0; i < count; i++) {
        NSString *name = NSStringFromClass(classes[i]);
        NSString *low = name.lowercaseString;
        if ([low containsString:@"media"] || [low containsString:@"audio"] || [low containsString:@"agc"] || [low containsString:@"voice"]) {
            likho([NSString stringWithFormat:@"CLASS: %@", name]);
            unsigned int mcount = 0;
            Method *methods = class_copyMethodList(classes[i], &mcount);
            for (unsigned int j = 0; j < mcount; j++) {
                NSString *sel = NSStringFromSelector(method_getName(methods[j]));
                NSString *slow = sel.lowercaseString;
                if ([slow containsString:@"gain"] || [slow containsString:@"agc"] || [slow containsString:@"volume"] || [slow containsString:@"loud"] || [slow containsString:@"mic"] || [slow containsString:@"level"]) {
                    likho([NSString stringWithFormat:@"  - %@", sel]);
                }
            }
            free(methods);
        }
    }
    free(classes);
    likho(@"--- khatam ---");
}
