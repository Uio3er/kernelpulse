#import "KernelBridge.h"
#import "MachStats.h"
#import "CppBench.hpp"
#import <mach-o/dyld.h>
#import <sys/sysctl.h>

@implementation SystemSnapshot
@end

@implementation KernelBridge

+ (NSString *)sysctlStringForKey:(const char *)key {
    size_t size = 0;
    sysctlbyname(key, NULL, &size, NULL, 0);
    if (size == 0) return @"Unknown";
    char *buffer = (char *)malloc(size);
    if (!buffer) return @"Unknown";
    sysctlbyname(key, buffer, &size, NULL, 0);
    NSString *result = [NSString stringWithUTF8String:buffer];
    free(buffer);
    return result ?: @"Unknown";
}

+ (SystemSnapshot *)captureSnapshot {
    RawSystemStats raw = get_raw_system_stats();
    SystemSnapshot *snap = [[SystemSnapshot alloc] init];
    snap.ramUsedMB = raw.ramUsedMB;
    snap.ramTotalMB = raw.ramTotalMB;
    snap.ramCompressedMB = raw.ramCompressedMB;
    snap.rxMegabytes = raw.rxMegabytes;
    snap.txMegabytes = raw.txMegabytes;
    snap.cpuCores = raw.cpuCores;
    snap.kernelVersion = [self sysctlStringForKey:"kern.osrelease"];
    snap.machineArch = [self sysctlStringForKey:"hw.machine"];

    NSMutableArray<NSString *> *dylibs = [NSMutableArray array];
    uint32_t imgCount = _dyld_image_count();
    for (uint32_t i = 0; i < imgCount && i < 45; i++) {
        const char *name = _dyld_get_image_name(i);
        if (name) {
            NSString *fullPath = [NSString stringWithUTF8String:name];
            if (fullPath) {
                [dylibs addObject:[fullPath lastPathComponent]];
            }
        }
    }
    snap.loadedDylibs = [dylibs copy];
    return snap;
}

+ (double)runCPUBenchmark {
    return run_cpp_cpu_benchmark();
}

@end
