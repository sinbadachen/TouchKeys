#include "Calibration.h"
#include <math.h>
TKPoint alignedPoint(Alignment m, TKPoint p) {
    return (TKPoint){m.a*p.x+m.b*p.y+m.tx,m.c*p.x+m.d*p.y+m.ty};
}
bool fitAlignment(const TKPoint raw[targetCount], Alignment *result) {
    // Three non-collinear points determine an affine transform. The fourth
    // independently checks the fit before we persist it.
    TKPoint p=raw[0], q=raw[1], r=raw[2];
    double ux=q.x-p.x, uy=q.y-p.y, vx=r.x-p.x, vy=r.y-p.y;
    double det=ux*vy-uy*vx;
    if (!(det < -.12)) return false;
    TKPoint t=targetPoint(0), u=targetPoint(1), v=targetPoint(2);
    Alignment m = {
        ((u.x-t.x)*vy-(v.x-t.x)*uy)/det,
        (ux*(v.x-t.x)-vx*(u.x-t.x))/det,
        ((u.y-t.y)*vy-(v.y-t.y)*uy)/det,
        (ux*(v.y-t.y)-vx*(u.y-t.y))/det,0,0
    };
    m.tx=t.x-m.a*p.x-m.b*p.y;
    m.ty=t.y-m.c*p.x-m.d*p.y;
    for (int i=0;i<targetCount;i++) {
        TKPoint actual=alignedPoint(m,raw[i]), expected=targetPoint(i);
        if (!(hypot(raw[i].x-expected.x,raw[i].y-expected.y)<.15 &&
              hypot(actual.x-expected.x,actual.y-expected.y)<.025)) return false;
    }
    *result=m;
    return true;
}
