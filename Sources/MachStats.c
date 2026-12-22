#include "MachStats.h"
#include <mach/mach.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

RawSystemStats get_raw_system_stats(void) {
    RawSystemStats stats = {0};
    strcpy(stats.wifiIP, "Не подключен");
    strcpy(stats.cellIP, "Не активен");

    size_t size = sizeof(stats.cpuCores);
    sysctlbyname("hw.ncpu", &stats.cpuCores, &size, NULL, 0);

    uint64_t totalMem = 0;
    size = sizeof(totalMem);
    sysctlbyname("hw.memsize", &totalMem, &size, NULL, 0);
    stats.ramTotalMB = totalMem / (1024.0 * 1024.0);

    struct timeval boottime;
    size = sizeof(boottime);
    if (sysctlbyname("kern.boottime", &boottime, &size, NULL, 0) == 0 && boottime.tv_sec != 0) {
        struct timeval now;
        gettimeofday(&now, NULL);
        stats.uptimeSeconds = now.tv_sec - boottime.tv_sec;
    }

    thread_array_t thread_list;
    mach_msg_type_number_t thread_count = 0;
    if (task_threads(mach_task_self(), &thread_list, &thread_count) == KERN_SUCCESS) {
        stats.activeThreads = (int)thread_count;
        vm_deallocate(mach_task_self(), (vm_offset_t)thread_list, thread_count * sizeof(thread_t));
    }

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
            if (!cursor->ifa_addr) continue;
            if (cursor->ifa_addr->sa_family == AF_LINK) {
                const struct if_data *ifd = (const struct if_data *)cursor->ifa_data;
                if (ifd) {
                    rxBytes += ifd->ifi_ibytes;
                    txBytes += ifd->ifi_obytes;
                }
            } else if (cursor->ifa_addr->sa_family == AF_INET) {
                struct sockaddr_in *sa = (struct sockaddr_in *)cursor->ifa_addr;
                char ipBuf[INET_ADDRSTRLEN];
                inet_ntop(AF_INET, &(sa->sin_addr), ipBuf, INET_ADDRSTRLEN);
                if (strcmp(cursor->ifa_name, "en0") == 0) {
                    strncpy(stats.wifiIP, ipBuf, sizeof(stats.wifiIP) - 1);
                } else if (strncmp(cursor->ifa_name, "pdp_ip", 6) == 0) {
                    strncpy(stats.cellIP, ipBuf, sizeof(stats.cellIP) - 1);
                }
            }
        }
        freeifaddrs(addrs);
    }
    stats.rxMegabytes = rxBytes / (1024.0 * 1024.0);
    stats.txMegabytes = txBytes / (1024.0 * 1024.0);

    return stats;
}

double run_c_disk_benchmark(const char *tempFilePath) {
    const size_t totalBytes = 32 * 1024 * 1024;
    const size_t chunkSize = 64 * 1024;
    uint8_t *buffer = (uint8_t *)malloc(chunkSize);
    if (!buffer) return 0.0;
    memset(buffer, 0xAB, chunkSize);

    struct timeval t1, t2;
    gettimeofday(&t1, NULL);

    FILE *fp = fopen(tempFilePath, "wb");
    if (!fp) {
        free(buffer);
        return 0.0;
    }
    for (size_t written = 0; written < totalBytes; written += chunkSize) {
        fwrite(buffer, 1, chunkSize, fp);
    }
    fflush(fp);
    fclose(fp);

    fp = fopen(tempFilePath, "rb");
    if (fp) {
        while (fread(buffer, 1, chunkSize, fp) > 0) {}
        fclose(fp);
    }
    remove(tempFilePath);
    free(buffer);

    gettimeofday(&t2, NULL);
    double elapsedSec = (t2.tv_sec - t1.tv_sec) + (t2.tv_usec - t1.tv_usec) / 1000000.0;
    if (elapsedSec <= 0.0) return 0.0;
    return (64.0 / elapsedSec);
}
