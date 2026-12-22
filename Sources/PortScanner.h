#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PortScanner : NSObject
+ (NSArray<NSString *> *)scanHost:(NSString *)ipAddress;
@end

NS_ASSUME_NONNULL_END
