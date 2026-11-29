#pragma once
typedef struct { int right, code; const char *label; } Key;
const Key *keyAt(double x, double y);

typedef struct { double x, y, w, h; } KeyRect;
const Key *keyInRow(int row, int column, KeyRect *rect);
typedef struct { double x, y; } TKPoint;
enum { targetCount = 4 };
TKPoint targetPoint(int index);
const Key *targetKey(int index);

enum { OpenMissionControl = -2, OpenLaunchpad = -3, EjectPosition = -1 };
typedef struct {
    int code, action;
    const char *name;
    int repeats;
} SystemKey;
const SystemKey *systemKey(int code);
