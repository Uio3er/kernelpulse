#ifndef MachStats_h
#define MachStats_h

#include <stdint.h>

typedef struct {
    double ramUsedMB;
    double ramTotalMB;
    double ramCompressedMB;
    double rxMegabytes;
    double txMegabytes;
    int cpuCores;
    int activeThreads;
    long uptimeSeconds;
    char wifiIP[64];
    char cellIP[64];
} RawSystemStats;

RawSystemStats get_raw_system_stats(void);
double run_c_disk_benchmark(const char *tempFilePath);

#endif
