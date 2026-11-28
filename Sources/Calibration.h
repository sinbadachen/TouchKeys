#pragma once
#include "Layout.h"
#include <stdbool.h>
typedef struct { double a,b,c,d,tx,ty; } Alignment;
TKPoint alignedPoint(Alignment m, TKPoint p);
bool fitAlignment(const TKPoint raw[targetCount], Alignment *result);
