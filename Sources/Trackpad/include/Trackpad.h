#pragma once
#include <stdint.h>

typedef struct {
    uint64_t timeNS;
    uint64_t session;
    int contacts;
    float pressure;
} PadFrame;

typedef enum {
    PadReady, PadMissingAPI, PadNoDevice, PadStartFailed
} PadStatus;

// One built-in trackpad. Call start and stop on the main thread.
PadStatus pad_start(void);
PadFrame pad_read(void);
void pad_stop(void);
