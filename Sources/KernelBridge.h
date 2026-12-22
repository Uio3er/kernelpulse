#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SystemSnapshot : NSObject
@property (nonatomic, assign) double ramUsedMB;
@property (nonatomic, assign) double ramTotalMB;
@property (nonatomic, assign) double ramCompressedMB;
@property (nonatomic, assign) double rxMegabytes;
@property (nonatomic, assign) double txMegabytes;
@property (nonatomic, assign) int cpuCores;
@property (nonatomic, copy) NSString *kernelVersion;
@property (nonatomic, copy) NSString *machineArch;
@property (nonatomic, strong) NSArray<NSString *> *loadedDylibs;
@end

@interface KernelBridge : NSObject
+ (SystemSnapshot *)captureSnapshot;
+ (double)runCPUBenchmark;
@end

NS_ASSUME_NONNULL_END
