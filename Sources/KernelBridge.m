#import "KernelBridge.h"
#import "MachStats.h"
#import "CppBench.hpp"
#import <UIKit/UIKit.h>
#import <mach-o/dyld.h>
#import <sys/sysctl.h>
#include <math.h>

@implementation SystemSnapshot
@end

@implementation KernelBridge

+ (void)initialize {
    if (self == [KernelBridge class]) {
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    }
}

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
    snap.activeThreads = raw.activeThreads;
    snap.wifiIP = [NSString stringWithUTF8String:raw.wifiIP] ?: @"—";
    snap.cellIP = [NSString stringWithUTF8String:raw.cellIP] ?: @"—";
    snap.kernelVersion = [self sysctlStringForKey:"kern.osrelease"];
    snap.machineArch = [self sysctlStringForKey:"hw.machine"];

    long days = raw.uptimeSeconds / 86400;
    long hours = (raw.uptimeSeconds % 86400) / 3600;
    long mins = (raw.uptimeSeconds % 3600) / 60;
    snap.uptimeFormatted = [NSString stringWithFormat:@"%ldд %ldч %ldм", days, hours, mins];

    NSProcessInfo *proc = [NSProcessInfo processInfo];
    snap.isLowPowerMode = proc.isLowPowerModeEnabled;
    switch (proc.thermalState) {
        case NSProcessInfoThermalStateNominal:
            snap.thermalLevel = 0;
            snap.thermalStateText = @"Норма (Холодный)";
            break;
        case NSProcessInfoThermalStateFair:
            snap.thermalLevel = 1;
            snap.thermalStateText = @"Тёплый (Лёгкий нагрев)";
            break;
        case NSProcessInfoThermalStateSerious:
            snap.thermalLevel = 2;
            snap.thermalStateText = @"Горячий (Троттлинг CPU)";
            break;
        case NSProcessInfoThermalStateCritical:
            snap.thermalLevel = 3;
            snap.thermalStateText = @"КРИТИЧЕСКИЙ ПЕРЕГРЕВ";
            break;
    }

    UIDevice *dev = [UIDevice currentDevice];
    float level = dev.batteryLevel;
    snap.batteryPercent = (level >= 0) ? (int)roundf(level * 100.0f) : -1;
    switch (dev.batteryState) {
        case UIDeviceBatteryStateCharging:
            snap.batteryStateText = @"Заряжается";
            break;
        case UIDeviceBatteryStateFull:
            snap.batteryStateText = @"Заряжен (100%)";
            break;
        case UIDeviceBatteryStateUnplugged:
            snap.batteryStateText = @"От батареи";
            break;
        default:
            snap.batteryStateText = @"Неизвестно";
            break;
    }

    NSMutableArray<NSString *> *dylibs = [NSMutableArray array];
    uint32_t imgCount = _dyld_image_count();
    for (uint32_t i = 0; i < imgCount && i < 50; i++) {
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

+ (double)runMultiCoreBenchmark:(int)cores {
    return run_cpp_multicore_benchmark(cores);
}

+ (double)runDiskBenchmark {
    NSString *tmp = [NSTemporaryDirectory() stringByAppendingPathComponent:@"kp_nvme_test.bin"];
    return run_c_disk_benchmark([tmp UTF8String]);
}

@end
