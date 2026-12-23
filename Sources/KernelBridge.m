#import "KernelBridge.h"
#import <UIKit/UIKit.h>
#include <sys/sysctl.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <fcntl.h>
#include <unistd.h>
#include <mach/mach.h>

@implementation KernelStats
@end

@implementation KernelBridge

+ (KernelStats *)fetchStats {
    KernelStats *s = [KernelStats new];
    s.osVersion = [[UIDevice currentDevice] systemVersion];
    s.cpuCores = [[NSProcessInfo processInfo] processorCount];
    s.ramTotalMB = [[NSProcessInfo processInfo] physicalMemory] / (1024.0 * 1024.0);

    char hw[64] = {0};
    size_t sz = sizeof(hw);
    sysctlbyname("hw.machine", hw, &sz, NULL, 0);
    s.modelCode = [NSString stringWithUTF8String:hw];

    struct timeval boottime;
    size_t bsz = sizeof(boottime);
    int mib[2] = {CTL_KERN, KERN_BOOTTIME};
    if (sysctl(mib, 2, &boottime, &bsz, NULL, 0) == 0) {
        s.uptimeSeconds = [[NSDate date] timeIntervalSince1970] - boottime.tv_sec;
    }

    vm_size_t pageSize;
    vm_statistics64_data_t vmStat;
    mach_msg_type_number_t count = sizeof(vmStat) / sizeof(natural_t);
    host_page_size(mach_host_self(), &pageSize);
    if (host_statistics64(mach_host_self(), HOST_VM_INFO, (host_info64_t)&vmStat, &count) == KERN_SUCCESS) {
        uint64_t used = (vmStat.active_count + vmStat.wire_count) * pageSize;
        s.ramUsedMB = used / (1024.0 * 1024.0);
    }

    processor_info_array_t cpuInfo;
    mach_msg_type_number_t numCpuInfo;
    natural_t numCPUs = 0;
    if (host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &numCPUs, &cpuInfo, &numCpuInfo) == KERN_SUCCESS) {
        uint64_t inUse = 0, total = 0;
        for (natural_t i = 0; i < numCPUs; i++) {
            uint64_t u = cpuInfo[CPU_STATE_MAX * i + CPU_STATE_USER] + cpuInfo[CPU_STATE_MAX * i + CPU_STATE_SYSTEM] + cpuInfo[CPU_STATE_MAX * i + CPU_STATE_NICE];
            inUse += u;
            total += u + cpuInfo[CPU_STATE_MAX * i + CPU_STATE_IDLE];
        }
        s.cpuUsage = total > 0 ? (double)inUse / (double)total * 100.0 : 0.0;
        vm_deallocate(mach_task_self(), (vm_address_t)cpuInfo, sizeof(integer_t) * numCpuInfo);
    }

    s.wifiIP = @"Не подключен";
    s.vpnInterface = @"Нет";
    s.vpnIP = @"—";
    s.vpnActive = NO;

    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) == 0) {
        for (struct ifaddrs *ifa = interfaces; ifa != NULL; ifa = ifa->ifa_next) {
            if (!ifa->ifa_addr || ifa->ifa_addr->sa_family != AF_INET) continue;
            NSString *name = [NSString stringWithUTF8String:ifa->ifa_name];
            char buf[INET_ADDRSTRLEN];
            inet_ntop(AF_INET, &((struct sockaddr_in *)ifa->ifa_addr)->sin_addr, buf, sizeof(buf));
            NSString *ip = [NSString stringWithUTF8String:buf];
            if ([name isEqualToString:@"en0"]) s.wifiIP = ip;
            else if ([name hasPrefix:@"utun"] || [name hasPrefix:@"ppp"]) {
                s.vpnInterface = name; s.vpnIP = ip; s.vpnActive = YES;
            }
        }
        freeifaddrs(interfaces);
    }

    CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock >= 0) {
        struct timeval tv = {1, 0};
        setsockopt(sock, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
        struct sockaddr_in addr = {0};
        addr.sin_family = AF_INET;
        addr.sin_port = htons(53);
        inet_pton(AF_INET, "1.1.1.1", &addr.sin_addr);
        if (connect(sock, (struct sockaddr *)&addr, sizeof(addr)) == 0) {
            s.pingMs = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0;
        } else {
            s.pingMs = -1;
        }
        close(sock);
    }
    return s;
}

+ (double)runCPUBenchmark {
    CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
    volatile double acc = 0;
    for (int i = 1; i <= 25000000; i++) acc += (i * 0.0001) / (i + 1);
    return (CFAbsoluteTimeGetCurrent() - start) * 1000.0;
}

+ (NSArray<NSNumber *> *)scanLocalPorts {
    int ports[] = {22, 80, 443, 1080, 3000, 5000, 8080, 8888, 62078};
    int count = sizeof(ports) / sizeof(ports[0]);
    NSMutableArray<NSNumber *> *openPorts = [NSMutableArray array];
    for (int i = 0; i < count; i++) {
        int p = ports[i];
        int sock = socket(AF_INET, SOCK_STREAM, 0);
        if (sock < 0) continue;
        fcntl(sock, F_SETFL, O_NONBLOCK);
        struct sockaddr_in addr = {0};
        addr.sin_family = AF_INET;
        addr.sin_port = htons(p);
        inet_pton(AF_INET, "127.0.0.1", &addr.sin_addr);
        connect(sock, (struct sockaddr *)&addr, sizeof(addr));
        fd_set set; FD_ZERO(&set); FD_SET(sock, &set);
        struct timeval tv = {0, 40000};
        if (select(sock + 1, NULL, &set, NULL, &tv) > 0) {
            int err = 0; socklen_t len = sizeof(err);
            getsockopt(sock, SOL_SOCKET, SO_ERROR, &err, &len);
            if (err == 0) [openPorts addObject:@(p)];
        }
        close(sock);
    }
    return openPorts;
}

+ (NSArray<NSString *> *)scanLocalNetwork {
    NSMutableArray<NSString *> *found = [NSMutableArray array];
    NSString *myIP = [self fetchStats].wifiIP;
    NSArray *parts = [myIP componentsSeparatedByString:@"."];
    if (parts.count != 4) return @[@"Wi-Fi не подключен"];
    NSString *prefix = [NSString stringWithFormat:@"%@.%@.%@.", parts[0], parts[1], parts[2]];

    for (int host = 1; host <= 40; host++) {
        NSString *target = [NSString stringWithFormat:@"%@%d", prefix, host];
        int ports[2] = {80, 62078};
        for (int idx = 0; idx < 2; idx++) {
            int sock = socket(AF_INET, SOCK_STREAM, 0);
            if (sock < 0) continue;
            fcntl(sock, F_SETFL, O_NONBLOCK);
            struct sockaddr_in addr = {0};
            addr.sin_family = AF_INET;
            addr.sin_port = htons(ports[idx]);
            inet_pton(AF_INET, [target UTF8String], &addr.sin_addr);
            connect(sock, (struct sockaddr *)&addr, sizeof(addr));
            fd_set set; FD_ZERO(&set); FD_SET(sock, &set);
            struct timeval tv = {0, 18000};
            if (select(sock + 1, NULL, &set, NULL, &tv) > 0) {
                int err = 0; socklen_t len = sizeof(err);
                getsockopt(sock, SOL_SOCKET, SO_ERROR, &err, &len);
                if (err == 0 || err == ECONNREFUSED) {
                    NSString *tag = (host == 1) ? @" (Роутер)" : (ports[idx] == 62078 ? @" (Apple)" : @"");
                    [found addObject:[NSString stringWithFormat:@"%@%@", target, tag]];
                    close(sock);
                    break;
                }
            }
            close(sock);
        }
    }
    return found.count > 0 ? found : @[@"Активных хостов не найдено"];
}

@end
