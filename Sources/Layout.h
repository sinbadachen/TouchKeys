#pragma once
typedef struct { int right, code; const char *label; } Key;
const Key *keyAt(double x, double y);

typedef struct { double x, y, w, h; } KeyRect;
const Key *keyInRow(int row, int column, KeyRect *rect);
typedef struct { double x, y; } TKPoint;
enum { targetCount = 4 };
TKPoint targetPoint(int index);
const Key *targetKey(int index);
