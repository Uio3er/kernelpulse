#include "MachStats.h"
#include <mach/mach.h>
#include <sys/sysctl.h>
#include <ifaddrs.h>
#include <net/if.h>

RawSystemStats get_raw_system_stats(void) {
    RawSystemStats stats = {0};

    size_t size = sizeof(stats.cpuCores);
    sysctlbyname("hw.ncpu", &stats.cpuCores, &size, NULL, 0);

    uint64_t totalMem = 0;
    size = sizeof(totalMem);
    sysctlbyname("hw.memsize", &totalMem, &size, NULL, 0);
    stats.ramTotalMB = totalMem / (1024.0 * 1024.0);

    vm_size_t pageSize;
    host_page_size(mach_host_self(), &pageSize);
    vm_statistics64_data_t vmStats;
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    if (host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&vmStats, &count) == KERN_SUCCESS) {
        double active = (vmStats.active_count + vmStats.wire_count) * pageSize / (1024.0 * 1024.0);
        double compressed = vmStats.compressor_page_count * pageSize / (1024.0 * 1024.0);
        stats.ramUsedMB = active + compressed;
        stats.ramCompressedMB = compressed;
    }

    struct ifaddrs *addrs = NULL;
    uint64_t rxBytes = 0, txBytes = 0;
    if (getifaddrs(&addrs) == 0) {
        for (struct ifaddrs *cursor = addrs; cursor != NULL; cursor = cursor->ifa_next) {
            if (cursor->ifa_addr && cursor->ifa_addr->sa_family == AF_LINK) {
                const struct if_data *ifd = (const struct if_data *)cursor->ifa_data;
                if (ifd) {
                    rxBytes += ifd->ifi_ibytes;
                    txBytes += ifd->ifi_obytes;
                }
            }
        }
        freeifaddrs(addrs);
    }
    stats.rxMegabytes = rxBytes / (1024.0 * 1024.0);
    stats.txMegabytes = txBytes / (1024.0 * 1024.0);

    return stats;
}
