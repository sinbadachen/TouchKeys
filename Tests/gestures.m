// Exercise the real frame handler with key delivery replaced by a recorder.
#define main touchKeysMain
#import "../Sources/main.m"
#undef main
#include <assert.h>

@interface Recorder : Controller
@property int emitted, code;
@property CGEventFlags flags;
@end
@implementation Recorder
- (void)postKey:(int)code flags:(CGEventFlags)flags {
    self.emitted++; self.code = code; self.flags = flags;
}
- (void)toggle:(id)sender { self.mode = self.mode == Off ? Typing : Off; }
@end
static void touch(Recorder *r, int phase, float x, float y, double t) {
    Contact c = {.path=1,.phase=phase,.x=x,.y=y};
    [r frame:&c count:1 time:t];
}
int main(void) {
    @autoreleasepool {
        Recorder *r = [Recorder new];
        r.strokes = [NSMutableDictionary dictionary];
        touch(r,3,.05,.95,1);
        touch(r,5,.05,.95,1.7);
        assert(r.mode == Typing);
        touch(r,3,.16,.21,2);
        assert(r.lowerOnly);
        touch(r,5,.16,.21,2.1);
        assert(r.emitted == 1 && r.code == 0 && !r.lowerOnly);
        touch(r,3,.16,.21,3);
        touch(r,4,.25,.21,3.05);
        touch(r,5,.16,.21,3.1);
        assert(r.emitted == 1);
        touch(r,3,.05,.12,4);
        touch(r,5,.05,.12,4.1);
        touch(r,3,.16,.21,5);
        touch(r,5,.16,.21,5.1);
        assert(r.flags == kCGEventFlagMaskShift && !r.modifiers);
        touch(r,3,.16,.7,6);
        touch(r,5,.16,.7,6.1);
        assert(r.emitted == 2);
        touch(r,3,.16,.21,7);
        Contact mixed[] = {{.path=1,.phase=4,.x=.16,.y=.21},{.path=2,.phase=3,.x=.6,.y=.8}};
        [r frame:mixed count:2 time:7.02];
        assert(!r.lowerOnly);
        [r frame:NULL count:0 time:7.1];
        assert(r.emitted == 3);
        touch(r,3,.05,.95,8);
        touch(r,5,.05,.95,8.7);
        assert(r.mode == Off);
        TKPoint raw[targetCount];
        for (int i=0;i<targetCount;i++) {
            TKPoint printed=targetPoint(i);
            raw[i]=(TKPoint){.025+.95*printed.x+.02*printed.y,.04+.98*printed.y};
        }
        Alignment m;
        assert(fitAlignment(raw,&m));
        for (int i=0;i<targetCount;i++) {
            TKPoint pt=alignedPoint(m,raw[i]);
            assert(keyAt(pt.x,pt.y)==targetKey(i));
        }
        r.alignment=m;
        r.aligned=YES;
        r.mode=Typing;
        touch(r,3,.025+.95*.16+.02*.21,.04+.98*.21,9);
        touch(r,5,.025+.95*.16+.02*.21,.04+.98*.21,9.1);
        assert(r.code==0 && r.emitted==4);
        raw[3]=raw[1];
        assert(!fitAlignment(raw,&m));
        raw[0]=raw[1];
        assert(!fitAlignment(raw,&m));
        puts("Translated, scaled and skewed paper, validation target and calibrated input passed.");
        puts("Synthetic tap, cancellation, modifier, mixed zones and toggle passed.");
    }
}
