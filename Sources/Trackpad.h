#pragma once
#import <Foundation/Foundation.h>
typedef struct {
    int frame;
    double timestamp;
    int path, phase, finger, hand;
    float x, y, vx, vy, signal;
    int reserved;
    float angle, major, minor, absoluteVector[4];
    int extra[2];
    float density;
} Contact;
_Static_assert(sizeof(Contact) == 96, "Unexpected contact ABI");
typedef void (*FrameCallback)(CFTypeRef, Contact *, size_t, double, size_t);
BOOL startTrackpad(FrameCallback callback);
void stopTrackpad(void);

BOOL trackpadConnected(void);
