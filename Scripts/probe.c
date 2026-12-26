#include "Trackpad.h"
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>

int main(void) {
    for (int i = 0; i < 2; ++i) {
        PadStatus status = pad_start();
        printf("Sensor start %d (0 = ready)\n", status);
        if (status != PadReady) return 1;
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.8, false);
        printf("Contact frames received: %s\n", pad_read().timeNS ? "yes" : "none");
        pad_stop();
        if (pad_read().timeNS) return 2;
    }
}
