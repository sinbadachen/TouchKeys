// Exercise the real frame handler with key delivery replaced by a recorder.
#define main touchKeysMain
#import "../Sources/main.m"
#undef main
#include <assert.h>
#include <IOKit/hidsystem/ev_keymap.h>

@interface Recorder : Controller
@property int emitted, code, systemCount, lastAction;
@property CGEventFlags flags;
@end
@implementation Recorder
- (void)performSystemAction:(int)action { self.systemCount++; self.lastAction=action; }
- (void)trackHeldKey:(Stroke *)s { [self startRepeatForStroke:s delay:.4 interval:.05]; }
- (BOOL)repeatDeviceAvailable { return YES; }
- (void)postKey:(int)code flags:(CGEventFlags)flags {
    self.emitted++; self.code = code; self.flags = flags;
}
- (void)toggle:(id)sender { self.mode = self.mode == Off ? Typing : Off; }
@end
static void touch(Recorder *r, int phase, float x, float y, double t) {
    Contact c = {.path=1,.phase=phase,.x=x,.y=y};
    [r frame:&c count:1 time:t];
}
static void testHeldShift(void) {
    for (int order=0;order<3;order++) {
        Recorder *r=[Recorder new];
        r.strokes=[NSMutableDictionary dictionary];
        r.mode=Typing;
        Contact shift={.path=2,.phase=3,.x=order==1 ? .95 : .05,.y=.12};
        [r frame:&shift count:1 time:0];
        shift.phase=4;
        Contact pair[]={{.path=1,.phase=3,.x=.81,.y=.12},shift};
        [r frame:pair count:2 time:.05];
        if (order==0) [r frame:&shift count:1 time:.12];
        if (order==1) [r frame:pair count:1 time:.12];
        [r frame:NULL count:0 time:.18];
        assert(r.emitted==1 && r.code==44 && r.flags==kCGEventFlagMaskShift && !r.modifiers);
        touch(r,3,.81,.12,.25);
        touch(r,5,.81,.12,.3);
        assert(r.emitted==2 && r.flags==0);
    }
    Recorder *r=[Recorder new];
    r.strokes=[NSMutableDictionary dictionary];
    r.mode=Typing;
    Contact pair[]={{.path=2,.phase=4,.x=.95,.y=.12},{.path=1,.phase=3,.x=.81,.y=.12}};
    [r frame:pair count:1 time:0];
    for (int i=1;i<=3;i++) {
        [r frame:pair count:2 time:i];
        [r frame:pair count:1 time:i+.1];
        assert(r.emitted==i && r.flags==kCGEventFlagMaskShift);
    }
    [r frame:NULL count:0 time:4];
    assert(!r.modifiers);
    puts("Both Shift keys, three release orders, repeated punctuation and clearing Shift passed.");
}
static void testUpperKeyboard(void) {
    Recorder *r=[Recorder new];
    r.keyboardOnTop=YES;
    r.strokes=[NSMutableDictionary dictionary];
    touch(r,3,.05,.965,0);
    touch(r,5,.05,.965,.8);
    assert(r.mode==Off);
    touch(r,3,.965,.965,1);
    touch(r,5,.965,.965,1.8);
    assert(r.mode==Typing && !r.emitted);
    touch(r,3,.16,.71,2);
    assert(r.keyboardOnly);
    touch(r,5,.16,.71,2.1);
    assert(r.emitted==1 && r.code==0);
    touch(r,3,.16,.21,3);
    assert(!r.keyboardOnly);
    touch(r,5,.16,.21,3.1);
    assert(r.emitted==1);
    touch(r,3,.965,.965,4);
    touch(r,5,.965,.965,4.8);
    assert(r.mode==Off);
    r.mode=Calibrating;
    for (int i=0;i<targetCount;i++) {
        TKPoint p=targetPoint(i);
        touch(r,3,p.x+.012,p.y+.5-.015,5+i);
        touch(r,5,p.x+.012,p.y+.5-.015,5.1+i);
    }
    assert(r.mode==Preview && r.aligned);
    r.aligned=NO;
    [r loadLayout];
    assert(r.aligned);
    r.mode=Typing;
    touch(r,3,.16+.012,.71-.015,10);
    touch(r,5,.16+.012,.71-.015,10.1);
    assert(r.code==0 && r.emitted==2);
    [NSUserDefaults.standardUserDefaults removeObjectForKey:r.calibrationKey];
    puts("Upper keyboard, lower pointer, relocated toggle and saved upper calibration passed.");
}
static void testKeyRepeat(void) {
    Recorder *r=[Recorder new];
    r.mode=Typing;
    r.strokes=[NSMutableDictionary dictionary];
    touch(r,3,.16,.21,1);
    NSTimer *timer=r.repeatTimer;
    assert(timer && fabs(timer.timeInterval-.05)<.0001);
    assert(fabs(timer.fireDate.timeIntervalSinceNow-.4)<.05);
    [timer fire]; [timer fire];
    assert(r.emitted==2 && r.code==0);
    touch(r,5,.16,.21,4);
    assert(!timer.valid && !r.repeatTimer && r.emitted==2);
    touch(r,3,.16,.21,5);
    timer=r.repeatTimer;
    touch(r,4,.26,.21,5.1);
    assert(!timer.valid);
    touch(r,5,.26,.21,6);
    assert(r.emitted==2);
    touch(r,3,.16,.21,7);
    timer=r.repeatTimer;
    r.mode=Off;
    assert(!timer.valid);
    puts("System repeat timing, repeated key, lift, slide and disable passed.");
}
static void testSystemRow(void) {
    const int expected[]={-1,NX_KEYTYPE_BRIGHTNESS_DOWN,NX_KEYTYPE_BRIGHTNESS_UP,
        OpenMissionControl,OpenLaunchpad,-1,-1,NX_KEYTYPE_PREVIOUS,NX_KEYTYPE_PLAY,
        NX_KEYTYPE_NEXT,NX_KEYTYPE_MUTE,NX_KEYTYPE_SOUND_DOWN,NX_KEYTYPE_SOUND_UP,NX_KEYTYPE_EJECT};
    for (int layout=0;layout<2;layout++) {
        Recorder *r=[Recorder new];
        r.strokes=[NSMutableDictionary dictionary];
        r.keyboardOnTop=layout;
        r.mode=Typing;
        for (int col=0;col<14;col++) {
            KeyRect rect;
            const Key *key=keyInRow(0,col,&rect);
            double x=rect.x+rect.w/2, y=rect.y+rect.h/2+.5*layout;
            int before=r.systemCount;
            touch(r,3,x,y,col);
            if (col==10 || col==8 || col==3 || col==4 || col==13) assert(!r.repeatTimer);
            touch(r,5,x,y,col+.1);
            if (col==13 && layout) { assert(r.systemCount==before && r.mode==Typing); continue; }
            if (expected[col]==-1) assert(r.code==key->code && r.systemCount==before);
            else assert(r.systemCount==before+1 && r.lastAction==expected[col]);
        }
        touch(r,3,.03,.025+.5*layout,16);
        touch(r,5,.03,.025+.5*layout,16.1);
        touch(r,3,.13,.46+.5*layout,17);
        touch(r,5,.13,.46+.5*layout,17.1);
        assert(r.code==122 && !r.flags && !r.modifiers);
        touch(r,3,.9,.46+.5*layout,18);
        assert(r.repeatTimer);
        int before=r.systemCount;
        [r.repeatTimer fire]; [r.repeatTimer fire];
        touch(r,5,.9,.46+.5*layout,19);
        assert(r.systemCount==before+2 && r.lastAction==NX_KEYTYPE_SOUND_UP);
    }
    puts("Both system rows, Eject/toggle, Fn fallback and volume repeat passed.");
}
static void testLanguageResources(void) {
    NSDictionary *examples=@{@"Japanese":@"a", @"Korean":@"ㅁ", @"Thai":@"ฟ", @"Hindi":@"ो",
        @"Spanish":@"a", @"Arabic":@"ش", @"French":@"q", @"Bengali":@"ো"};
    Controller *controller=[Controller new];
    NSString *resources=@"build/TouchKeys.app/Contents/Resources";
    for (NSString *language in examples) {
        NSString *path=[resources stringByAppendingPathComponent:[language stringByAppendingPathExtension:@"json"]];
        NSData *data=[NSData dataWithContentsOfFile:path];
        assert(data);
        controller.profile=[NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        assert([controller.profile[@"keys"] count]==47);
        assert([controller.profile[@"keys"][@"0"][0] isEqual:examples[language]]);
        assert([controller.profile[@"sourceID"] length]);
        for (int layout=0;layout<2;layout++) {
            controller.keyboardOnTop=layout;
            NSString *pdf=[[resources stringByAppendingPathComponent:controller.overlayName] stringByAppendingPathExtension:@"pdf"];
            assert([NSFileManager.defaultManager fileExistsAtPath:pdf]);
        }
    }
    puts("Eight language maps and both bundled PDFs per language passed.");
}
int main(void) {
    @autoreleasepool {
        testLanguageResources();
        testSystemRow();
        testKeyRepeat();
        testHeldShift();
        testUpperKeyboard();
        Recorder *r = [Recorder new];
        r.strokes = [NSMutableDictionary dictionary];
        touch(r,3,.05,.95,1);
        touch(r,5,.05,.95,1.7);
        assert(r.mode == Typing);
        touch(r,3,.16,.21,2);
        assert(r.keyboardOnly);
        touch(r,5,.16,.21,2.1);
        assert(r.emitted == 1 && r.code == 0 && !r.keyboardOnly);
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
        assert(!r.keyboardOnly);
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
