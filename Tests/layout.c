#include "../Sources/Layout.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    assert(!keyAt(.5,.5) && !keyAt(-.01,0));
    assert(keyAt(.1,.005)->code == 59);
    assert(keyAt(.15,.29)->code == 12);
    assert(keyAt(.16,.21)->code == 0);
    assert(keyAt(.20,.12)->code == 6);
    assert(keyAt(.5,.03)->code == 49);
    assert(keyAt(.9,.02)->code == 125 && keyAt(.9,.06)->code == 126);
    for (int x=0;x<=100;++x)
        for (int y=0;y<50;++y) assert(keyAt(x/100.,y/100.));
    puts("Layout coverage, split boundary, letter rows and arrows passed.");
}
