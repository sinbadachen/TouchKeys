#import "Trackpad.h"
#import <dlfcn.h>
static CFTypeRef device;
static int (*stop)(CFTypeRef);
static void (*releaseDevice)(CFTypeRef);
BOOL startTrackpad(FrameCallback callback) {
    void *lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_LOCAL | RTLD_LAZY);
    if (!lib) return NO;
    CFTypeRef (*create)(void) = dlsym(lib, "MTDeviceCreateDefault");
    void (*observe)(CFTypeRef,FrameCallback) = dlsym(lib, "MTRegisterContactFrameCallback");
    int (*start)(CFTypeRef,int) = dlsym(lib, "MTDeviceStart");
    stop = dlsym(lib, "MTDeviceStop");
    releaseDevice = dlsym(lib, "MTDeviceRelease");
    if (!create || !observe || !start || !stop || !releaseDevice) return NO;
    device = create();
    if (!device) return NO;
    observe(device, callback);
    if (start(device, 0) == 0) return YES;
    releaseDevice(device);
    device = NULL;
    return NO;
}
void stopTrackpad(void) {
    if (device) { stop(device); releaseDevice(device); device = NULL; }
}
