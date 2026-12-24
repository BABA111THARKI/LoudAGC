#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <string.h>

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3*NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        NSMutableString *out = [NSMutableString string];
        NSArray *keys = @[@"agc",@"gain",@"noise",@"echo",@"suppress",@"aec",@"webrtc",@"apm"];
        for (uint32_t i = 0; i < _dyld_image_count(); i++) {
            NSString *path = [NSString stringWithUTF8String:_dyld_get_image_name(i)];
            if (![path containsString:@"audiotools"] && ![path containsString:@"MediaSDK"] && ![path containsString:@"CStoreMediaEngineKit"] && ![path hasSuffix:@"/app"]) continue;
            [out appendFormat:@"\n=== %@ ===\n", path.lastPathComponent];
            const struct mach_header_64 *hdr = (void *)_dyld_get_image_header(i);
            intptr_t slide = _dyld_get_image_vmaddr_slide(i);
            struct load_command *lc = (void *)((char *)hdr + sizeof(*hdr));
            struct symtab_command *symtab = NULL;
            uintptr_t linkedit = 0;
            for (uint32_t j = 0; j < hdr->ncmds; j++) {
                if (lc->cmd == LC_SYMTAB) symtab = (void *)lc;
                if (lc->cmd == LC_SEGMENT_64) {
                    struct segment_command_64 *seg = (void *)lc;
                    if (!strcmp(seg->segname, "__LINKEDIT")) linkedit = slide + seg->vmaddr - seg->fileoff;
                }
                lc = (void *)((char *)lc + lc->cmdsize);
            }
            if (!symtab || !linkedit) { [out appendString:@"no symtab\n"]; continue; }
            struct nlist_64 *syms = (void *)(linkedit + symtab->symoff);
            char *strs = (void *)(linkedit + symtab->stroff);
            for (uint32_t s = 0; s < symtab->nsyms; s++) {
                if (!syms[s].n_un.n_strx) continue;
                NSString *name = [NSString stringWithUTF8String:strs + syms[s].n_un.n_strx];
                NSString *low = name.lowercaseString;
                for (NSString *k in keys) if ([low containsString:k]) { [out appendFormat:@"%@\n", name]; break; }
            }
        }
        NSString *doc = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
        [out writeToFile:[doc stringByAppendingPathComponent:@"loudagc.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    });
}
