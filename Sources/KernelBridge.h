#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KernelStats : NSObject
@property (nonatomic, assign) double cpuUsage;
@property (nonatomic, assign) double ramUsedMB;
@property (nonatomic, assign) double ramTotalMB;
@property (nonatomic, assign) NSInteger cpuCores;
@property (nonatomic, copy) NSString *modelCode;
@property (nonatomic, copy) NSString *osVersion;
@property (nonatomic, copy) NSString *wifiIP;
@property (nonatomic, copy) NSString *vpnInterface;
@property (nonatomic, copy) NSString *vpnIP;
@property (nonatomic, assign) BOOL vpnActive;
@property (nonatomic, assign) double pingMs;
@property (nonatomic, assign) NSTimeInterval uptimeSeconds;
@end

@interface KernelBridge : NSObject
+ (KernelStats *)fetchStats;
+ (double)runCPUBenchmark;
+ (NSArray<NSNumber *> *)scanLocalPorts;
+ (NSArray<NSString *> *)scanLocalNetwork;
@end

NS_ASSUME_NONNULL_END
