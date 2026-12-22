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
} RawSystemStats;

RawSystemStats get_raw_system_stats(void);

#endif
