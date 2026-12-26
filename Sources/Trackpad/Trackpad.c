#include "Trackpad.h"
#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <os/lock.h>
#include <stddef.h>
#include <time.h>

// Private MultitouchSupport ABI. See NOTES.md and THIRD_PARTY.txt.
// Only read the fields needed to isolate one continuous contact.
typedef struct {
    int frame;
    double timestamp;
    int identifier, state;
    char unused[28];
    float pressure;
    char tail[40];
} Contact;
_Static_assert(sizeof(Contact) == 96 && offsetof(Contact, pressure) == 52, "Unexpected contact layout");
typedef const void *Device;
typedef void (*Receiver)(Device, const Contact *, int, double, int);

static CFArrayRef (*createList)(void);
static bool (*builtIn)(Device);
static void *(*actuator)(Device);
static void (*subscribe)(Device, Receiver);
static void (*unsubscribe)(Device, Receiver);
static int (*start)(Device, int);
static int (*stop)(Device);
static bool (*running)(Device);

static bool loadAPI(void) {
    static void *framework;
    if (!framework) framework = dlopen(
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
        RTLD_LOCAL | RTLD_LAZY);
    if (!framework) return false;
    createList = dlsym(framework, "MTDeviceCreateList");
    builtIn = dlsym(framework, "MTDeviceIsBuiltIn");
    actuator = dlsym(framework, "MTDeviceGetMTActuator");
    subscribe = dlsym(framework, "MTRegisterContactFrameCallback");
    unsubscribe = dlsym(framework, "MTUnregisterContactFrameCallback");
    start = dlsym(framework, "MTDeviceStart");
    stop = dlsym(framework, "MTDeviceStop");
    running = dlsym(framework, "MTDeviceIsRunning");
    return createList && builtIn && actuator && subscribe && unsubscribe && start && stop && running;
}

static os_unfair_lock lock = OS_UNFAIR_LOCK_INIT;
static Device active;
static PadFrame latest;
static int previousID;

static void receive(Device source, const Contact *contacts, int count, double time, int frame) {
    int id = 0, touches = 0;
    float pressure = 0;
    for (int i = 0; contacts && i < count && count <= 32; ++i) {
        if (contacts[i].state == 3 || contacts[i].state == 4) {
            ++touches;
            pressure = contacts[i].pressure;
            id = contacts[i].identifier;
        }
    }
    os_unfair_lock_lock(&lock);
    if (active && source == active) {
        // Preserve a lift or a second contact even between UI polls.
        if (touches != 1 || latest.contacts != 1 || id != previousID) latest.session++;
        previousID = id;
        latest.contacts = touches;
        latest.pressure = touches == 1 ? pressure : 0;
        latest.timeNS = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    }
    os_unfair_lock_unlock(&lock);
}

PadFrame pad_read(void) {
    os_unfair_lock_lock(&lock);
    PadFrame result = latest;
    os_unfair_lock_unlock(&lock);
    return result;
}

void pad_stop(void) {
    os_unfair_lock_lock(&lock);
    Device old = active;
    active = NULL;
    latest = (PadFrame){0};
    os_unfair_lock_unlock(&lock);
    if (old) {
        unsubscribe(old, receive);
        stop(old);
        CFRelease(old);
    }
}

PadStatus pad_start(void) {
    pad_stop();
    if (!loadAPI()) return PadMissingAPI;
    CFArrayRef list = createList();
    if (!list) return PadNoDevice;
    Device selected = NULL;
    for (CFIndex i = 0; i < CFArrayGetCount(list); ++i) {
        Device candidate = CFArrayGetValueAtIndex(list, i);
        if (builtIn(candidate) && actuator(candidate)) {
            selected = CFRetain(candidate);
            break;
        }
    }
    CFRelease(list);
    if (!selected) return PadNoDevice;
    os_unfair_lock_lock(&lock);
    active = selected;
    os_unfair_lock_unlock(&lock);
    subscribe(selected, receive);
    start(selected, 0);
    if (!running(selected)) {
        pad_stop();
        return PadStartFailed;
    }
    return PadReady;
}
