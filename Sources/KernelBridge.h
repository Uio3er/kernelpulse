#import <Foundation/Foundation.h>
#import "PortScanner.h"

NS_ASSUME_NONNULL_BEGIN

@interface SystemSnapshot : NSObject
@property (nonatomic, assign) double ramUsedMB;
@property (nonatomic, assign) double ramTotalMB;
@property (nonatomic, assign) double ramCompressedMB;
@property (nonatomic, assign) double rxMegabytes;
@property (nonatomic, assign) double txMegabytes;
@property (nonatomic, assign) int cpuCores;
@property (nonatomic, assign) int activeThreads;
@property (nonatomic, copy) NSString *uptimeFormatted;
@property (nonatomic, copy) NSString *wifiIP;
@property (nonatomic, copy) NSString *cellIP;
@property (nonatomic, copy) NSString *kernelVersion;
@property (nonatomic, copy) NSString *machineArch;
@property (nonatomic, copy) NSString *thermalStateText;
@property (nonatomic, assign) int thermalLevel;
@property (nonatomic, assign) int batteryPercent;
@property (nonatomic, copy) NSString *batteryStateText;
@property (nonatomic, assign) BOOL isLowPowerMode;
@property (nonatomic, strong) NSArray<NSString *> *loadedDylibs;
@end

@interface KernelBridge : NSObject
+ (SystemSnapshot *)captureSnapshot;
+ (double)runCPUBenchmark;
+ (double)runMultiCoreBenchmark:(int)cores;
+ (double)runDiskBenchmark;
@end

NS_ASSUME_NONNULL_END
