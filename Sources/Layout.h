#pragma once
typedef struct { int right, code; const char *label; } Key;
const Key *keyAt(double x, double y);
