#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#import <ApplicationServices/ApplicationServices.h>
#import <IOKit/hidsystem/IOLLEvent.h>
#import "Trackpad.h"
#import "Calibration.h"

typedef NS_ENUM(int, Mode) { Off, Preview, Typing, Calibrating };
@interface Stroke : NSObject
@property double x, y, started;
@property const Key *key;
@property BOOL corner, cancelled;
@property BOOL shifted, usedAsShift, repeated;
@property CGEventFlags repeatModifiers;
@end
@implementation Stroke
@end

@interface Controller : NSObject <NSApplicationDelegate> {
    TKPoint samples[targetCount];
    NSInteger sampleIndex;
    double acceptAfter;
}
@property BOOL keyboardOnTop;
@property NSDictionary *profile;
@property NSMenu *languages;
@property NSMenuItem *layoutOneItem, *layoutTwoItem;
@property Alignment alignment;
@property BOOL aligned;
@property NSStatusItem *item;
@property NSMenuItem *feedback, *switchItem, *previewItem, *calibrationItem;
@property NSMutableDictionary<NSNumber *,Stroke *> *strokes;
@property (nonatomic) Mode mode;
@property BOOL available, keyboardOnly;
@property NSTimer *repeatTimer;
@property double blockUntil;
@property CGEventFlags modifiers;
@property CFMachPortRef tap;
- (void)frame:(const Contact *)contacts count:(size_t)count time:(double)time;
@end
static Controller *controller;
static void receiveFrame(CFTypeRef device, Contact *contacts, size_t count, double time, size_t frame) {
    if (count > 32 || (count && !contacts)) return;
    @autoreleasepool {
        NSData *copy = [NSData dataWithBytes:contacts length:count*sizeof(Contact)];
        dispatch_async(dispatch_get_main_queue(), ^{
            [controller frame:copy.bytes count:count time:time];
        });
    }
}
static CGEventRef filter(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *context) {
    static BOOL blockedDown, passedDown;
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        blockedDown = passedDown = NO;
        [controller setMode:Off];
        CGEventTapEnable(controller.tap, true);
        return event;
    }
    BOOL block = controller.mode == Typing &&
        (controller.keyboardOnly || NSProcessInfo.processInfo.systemUptime < controller.blockUntil);
    if (type == kCGEventLeftMouseDown) { blockedDown = block; passedDown = !block; }
    if (type == kCGEventLeftMouseUp) {
        BOOL swallow = blockedDown;
        blockedDown = passedDown = NO;
        return swallow ? NULL : event;
    }
    if (type == kCGEventLeftMouseDragged) return blockedDown ? NULL : event;
    return block && !passedDown ? NULL : event;
}
static CGEventFlags modifier(int key) {
    switch (key) {
        case 56: case 60: return kCGEventFlagMaskShift;
        case 55: case 54: return kCGEventFlagMaskCommand;
        case 58: case 61: return kCGEventFlagMaskAlternate;
        case 59: return kCGEventFlagMaskControl;
        case 63: return kCGEventFlagMaskSecondaryFn;
        default: return 0;
    }
}
@implementation Controller
- (void)stopRepeating {
    [self.repeatTimer invalidate];
    self.repeatTimer=nil;
}
- (void)repeatKey:(NSTimer *)timer {
    Stroke *s=timer.userInfo;
    if (timer!=self.repeatTimer || s.cancelled || self.mode!=Typing) return;
    if (![self repeatDeviceAvailable]) {
        s.cancelled=YES;
        [self stopRepeating];
        return;
    }
    if (!s.repeated) {
        s.repeatModifiers=self.modifiers;
        self.modifiers=0;
        self.item.button.title=@"TK On";
        s.repeated=YES;
    }
    CGEventFlags flags=s.repeatModifiers;
    for (Stroke *other in self.strokes.allValues) {
        if (!other.cancelled && other.key && modifier(other.key->code)==kCGEventFlagMaskShift)
            flags |= kCGEventFlagMaskShift;
    }
    [self sendKey:s.key->code flags:flags];
}
- (BOOL)repeatDeviceAvailable { return trackpadConnected(); }
- (void)trackHeldKey:(Stroke *)s {
    [self startRepeatForStroke:s delay:NSEvent.keyRepeatDelay interval:NSEvent.keyRepeatInterval];
}
- (void)startRepeatForStroke:(Stroke *)s delay:(double)delay interval:(double)interval {
    [self stopRepeating];
    if (!(interval>0 && delay>=0 && isfinite(interval) && isfinite(delay))) return;
    self.repeatTimer=[[NSTimer alloc] initWithFireDate:[NSDate dateWithTimeIntervalSinceNow:delay]
        interval:interval target:self selector:@selector(repeatKey:) userInfo:s repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:self.repeatTimer forMode:NSRunLoopCommonModes];
}
- (void)performSystemAction:(int)action {
    if (action==OpenMissionControl || action==OpenLaunchpad) {
        NSString *name=action==OpenMissionControl ? @"Mission Control" : @"Launchpad";
        NSString *path=[NSString stringWithFormat:@"/System/Applications/%@.app",name];
        if (action==OpenLaunchpad && ![NSFileManager.defaultManager fileExistsAtPath:path])
            path=@"/Applications";
        if (![NSWorkspace.sharedWorkspace openURL:[NSURL fileURLWithPath:path]])
            self.feedback.title=[NSString stringWithFormat:@"Could not open %@",name];
        return;
    }
    for (int i=0;i<2;i++) {
        NSInteger state=(i==0 ? NX_KEYDOWN : NX_KEYUP)<<8;
        NSEvent *event=[NSEvent otherEventWithType:NSEventTypeSystemDefined location:NSZeroPoint
            modifierFlags:state timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:0
            context:nil subtype:NX_SUBTYPE_AUX_CONTROL_BUTTONS data1:(action<<16)|state data2:-1];
        if (event.CGEvent) CGEventPost(kCGHIDEventTap,event.CGEvent);
    }
}
- (void)sendKey:(int)code flags:(CGEventFlags)flags {
    const SystemKey *control=systemKey(code);
    if (control && (code==EjectPosition || !(flags & kCGEventFlagMaskSecondaryFn))) {
        [self performSystemAction:control->action];
    } else {
        [self postKey:code flags:(control ? flags & ~kCGEventFlagMaskSecondaryFn : flags)];
    }
}
- (void)postKey:(int)code flags:(CGEventFlags)flags {
    CGEventRef down = CGEventCreateKeyboardEvent(NULL,code,true);
    CGEventRef up = CGEventCreateKeyboardEvent(NULL,code,false);
    if (down && up) {
        flags |= CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState);
        if (self.profile) {
            CGEventSetIntegerValueField(down,kCGKeyboardEventKeyboardType,gestaltThirdPartyANSIKbd);
            CGEventSetIntegerValueField(up,kCGKeyboardEventKeyboardType,gestaltThirdPartyANSIKbd);
        }
        CGEventSetFlags(down,flags);
        CGEventSetFlags(up,flags);
        CGEventPost(kCGHIDEventTap,down);
        CGEventPost(kCGHIDEventTap,up);
    }
    if (down) CFRelease(down);
    if (up) CFRelease(up);
}
- (NSMenuItem *)add:(NSString *)title action:(SEL)action {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:@""];
    item.target = self;
    [self.item.menu addItem:item];
    return item;
}
- (void)addLanguageMenu {
    NSMenuItem *parent=[self add:@"Keyboard language" action:nil];
    self.languages=[NSMenu new];
    parent.submenu=self.languages;
    NSString *saved=[NSUserDefaults.standardUserDefaults stringForKey:@"keyboardLanguage"];
    NSMenuItem *original=[self.languages addItemWithTitle:@"English / 中文" action:@selector(selectLanguage:) keyEquivalent:@""];
    original.target=self;
    original.state=NSControlStateValueOn;
    NSArray *files=[NSBundle.mainBundle URLsForResourcesWithExtension:@"json" subdirectory:nil];
    for (NSURL *url in [files sortedArrayUsingComparator:^NSComparisonResult(NSURL *a,NSURL *b) {
        return [a.lastPathComponent compare:b.lastPathComponent];
    }]) {
        NSData *data=[NSData dataWithContentsOfURL:url];
        NSDictionary *p=data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        if (!p[@"sourceID"] || !p[@"keys"]) continue;
        NSString *title=[NSString stringWithFormat:@"%@ · %@",p[@"language"],p[@"nativeName"]];
        NSMenuItem *item=[self.languages addItemWithTitle:title action:@selector(selectLanguage:) keyEquivalent:@""];
        item.target=self;
        item.representedObject=p;
        if ([saved isEqual:p[@"language"]]) {
            self.profile=p;
            item.state=NSControlStateValueOn;
            original.state=NSControlStateValueOff;
        }
    }
}
- (BOOL)activateSource:(NSString *)sourceID {
    NSDictionary *filter=@{(__bridge id)kTISPropertyInputSourceID:sourceID};
    NSArray *sources=CFBridgingRelease(TISCreateInputSourceList((__bridge CFDictionaryRef)filter,false));
    for (id obj in sources) {
        if (TISSelectInputSource((__bridge TISInputSourceRef)obj)==noErr) return YES;
    }
    return NO;
}
- (void)selectLanguage:(NSMenuItem *)item {
    self.profile=item.representedObject;
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    if (self.profile) [defaults setObject:self.profile[@"language"] forKey:@"keyboardLanguage"];
    else [defaults removeObjectForKey:@"keyboardLanguage"];
    for (NSMenuItem *choice in self.languages.itemArray)
        choice.state=(choice==item ? NSControlStateValueOn : NSControlStateValueOff);
    [self setMode:self.mode==Calibrating ? Preview : self.mode];
    if (self.profile && ![self activateSource:self.profile[@"sourceID"]]) {
        [self setMode:Preview];
        self.feedback.title=[NSString stringWithFormat:@"Add %@ in macOS Keyboard → Input Sources",self.profile[@"inputName"]];
    } else {
        if (!self.profile) [self activateSource:@"com.apple.keylayout.US"];
        self.feedback.title=self.profile[@"inputName"] ?: @"Choose English or Chinese in the macOS input menu";
    }
}
- (NSString *)overlayName {
    if (self.profile)
        return [NSString stringWithFormat:@"%@-Layout-%d",self.profile[@"language"],self.keyboardOnTop ? 2 : 1];
    return self.keyboardOnTop ? @"TouchKeys-Magic-Trackpad-Layout-2" : @"TouchKeys-Magic-Trackpad";
}
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.strokes = [NSMutableDictionary dictionary];
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    self.item.menu = [NSMenu new];
    self.feedback = [self add:@"Ready" action:nil];
    self.switchItem = [self add:@"Enable typing" action:@selector(toggle:)];
    self.previewItem = [self add:@"Preview touches" action:@selector(preview:)];
    [self addLanguageMenu];
    self.layoutOneItem=[self add:@"Layout 1 · Keyboard below" action:@selector(selectLayout:)];
    self.layoutTwoItem=[self add:@"Layout 2 · Keyboard above" action:@selector(selectLayout:)];
    [self add:@"Open printable layout…" action:@selector(openLayout:)];
    self.calibrationItem=[self add:@"Calibrate printed layout…" action:@selector(calibrate:)];
    [self add:@"Reset calibration" action:@selector(resetCalibration:)];
    self.keyboardOnTop=[NSUserDefaults.standardUserDefaults boolForKey:@"keyboardOnTop"];
    [self loadLayout];
    [self add:@"Quit" action:@selector(quit:)];
    self.available = startTrackpad(receiveFrame);
    [self setMode:Off];
    if (!self.available) self.feedback.title = @"Trackpad unavailable • reconnect and relaunch";
}
- (NSString *)calibrationKey {
    return self.keyboardOnTop ? @"paperCalibrationTopV1" : @"paperCalibrationV1";
}
- (void)loadLayout {
    self.layoutOneItem.state=self.keyboardOnTop ? NSControlStateValueOff : NSControlStateValueOn;
    self.layoutTwoItem.state=self.keyboardOnTop ? NSControlStateValueOn : NSControlStateValueOff;
    self.aligned=NO;
    NSArray *saved = [NSUserDefaults.standardUserDefaults arrayForKey:self.calibrationKey];
    if (saved.count == targetCount*2) {
        BOOL numeric = YES;
        for (id value in saved) numeric &= [value isKindOfClass:NSNumber.class];
        if (numeric) {
            for (int i=0;i<targetCount;i++)
                samples[i]=(TKPoint){[saved[2*i] doubleValue],[saved[2*i+1] doubleValue]};
            self.aligned=fitAlignment(samples,&_alignment);
        }
    }
}
- (void)selectLayout:(NSMenuItem *)item {
    BOOL onTop=item==self.layoutTwoItem;
    if (self.keyboardOnTop==onTop) return;
    self.keyboardOnTop=onTop;
    [NSUserDefaults.standardUserDefaults setBool:onTop forKey:@"keyboardOnTop"];
    [self loadLayout];
    [self setMode:self.mode==Calibrating ? Off : self.mode];
    self.feedback.title=onTop ? @"Keyboard above • hold the top-right key to toggle" : @"Keyboard below • hold the top-left corner to toggle";
}
- (void)setMode:(Mode)mode {
    [self stopRepeating];
    _mode = mode;
    [self.calibrationItem setTitle:mode == Calibrating ? @"Cancel calibration" : @"Calibrate printed layout…"];
    self.keyboardOnly = NO;
    self.blockUntil = 0;
    self.modifiers = 0;
    for (Stroke *s in self.strokes.allValues) s.cancelled = YES;
    self.item.button.title = @[@"TK Off",@"TK Preview",@"TK On",@"TK Cal"][mode];
    self.switchItem.title = mode == Typing ? @"Disable typing" : @"Enable typing";
    self.previewItem.title = mode == Preview ? @"End preview" : @"Preview touches";
}
- (void)openLayout:(id)sender {
    NSURL *pdf=[NSBundle.mainBundle URLForResource:self.overlayName withExtension:@"pdf"];
    if (pdf) [NSWorkspace.sharedWorkspace openURL:pdf];
}
- (void)promptTarget {
    NSString *prompt = [NSString stringWithFormat:@"Tap %ld · %@", (long)sampleIndex+1, @(targetKey((int)sampleIndex)->label)];
    self.item.button.title=prompt;
    self.feedback.title=@"Tap the center dot on the printed key";
}
- (void)calibrate:(id)sender {
    if (!self.available) return;
    if (self.mode == Calibrating) {
        [self setMode:Off];
        self.feedback.title=@"Calibration cancelled";
        return;
    }
    [self setMode:Calibrating];
    sampleIndex=0;
    acceptAfter=NSProcessInfo.processInfo.systemUptime+.35;
    [self promptTarget];
}
- (void)resetCalibration:(id)sender {
    [self setMode:Off];
    self.aligned=NO;
    [NSUserDefaults.standardUserDefaults removeObjectForKey:self.calibrationKey];
    self.feedback.title=@"Default layout restored";
}
- (void)recordSample:(TKPoint)point {
    samples[sampleIndex++]=point;
    if (sampleIndex < targetCount) { [self promptTarget]; return; }
    if (!fitAlignment(samples,&_alignment)) {
        sampleIndex=0;
        [self promptTarget];
        self.feedback.title=@"Taps did not align • start again at dot 1";
        NSBeep();
        return;
    }
    self.aligned=YES;
    NSMutableArray *values=[NSMutableArray array];
    for (int i=0;i<targetCount;i++) {
        [values addObject:@(samples[i].x)];
        [values addObject:@(samples[i].y)];
    }
    [NSUserDefaults.standardUserDefaults setObject:values forKey:self.calibrationKey];
    [self setMode:Preview];
    self.feedback.title=@"Calibration saved • preview a key";
}
- (void)quit:(id)sender { [NSApp terminate:self]; }
- (void)preview:(id)sender { if (self.available) [self setMode:self.mode == Preview ? Off : Preview]; }
- (void)toggle:(id)sender {
    if (!self.available) return;
    if (self.mode == Typing) { [self setMode:Off]; return; }
    if (self.profile && ![self activateSource:self.profile[@"sourceID"]]) {
        self.feedback.title=[NSString stringWithFormat:@"Add %@ in macOS Keyboard → Input Sources",self.profile[@"inputName"]];
        return;
    }
    if (!AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{(__bridge NSString *)kAXTrustedCheckOptionPrompt:@YES})) {
        self.feedback.title = @"Allow Accessibility, then enable typing";
        return;
    }
    if (!self.tap) {
        CGEventMask mask = CGEventMaskBit(kCGEventMouseMoved) | CGEventMaskBit(kCGEventScrollWheel)
            | CGEventMaskBit(kCGEventLeftMouseDown) | CGEventMaskBit(kCGEventLeftMouseUp) | CGEventMaskBit(kCGEventLeftMouseDragged);
        self.tap = CGEventTapCreate(kCGSessionEventTap,kCGHeadInsertEventTap,kCGEventTapOptionDefault,mask,filter,NULL);
        if (!self.tap) { self.feedback.title = @"Pointer filter unavailable • check macOS permissions"; return; }
        CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(NULL,self.tap,0);
        CFRunLoopAddSource(CFRunLoopGetMain(),source,kCFRunLoopCommonModes);
        CFRelease(source);
    }
    self.feedback.title = self.keyboardOnTop ? @"Tap a key in the upper half" : @"Tap a key in the lower half";
    [self setMode:Typing];
}
- (void)frame:(const Contact *)contacts count:(size_t)count time:(double)time {
    NSMutableSet *active = [NSMutableSet set];
    BOOL hasPointer = NO, hasKeyboard = NO;
    for (size_t i=0; i<count; ++i) {
        Contact c = contacts[i];
        if (c.phase < 3 || c.phase > 5) continue;
        TKPoint point={c.x,c.y - (self.keyboardOnTop ? .5 : 0)};
        if (self.aligned && self.mode != Calibrating) point=alignedPoint(self.alignment,point);
        NSNumber *identity = @(c.path);
        Stroke *s = self.strokes[identity];
        if (c.phase == 5 && !s) continue;
        if (!s) {
            s = [Stroke new];
            s.x=c.x; s.y=c.y; s.started=time;
            s.key = keyAt(point.x,point.y);
            s.corner = self.keyboardOnTop ? (s.key && s.key->code == EjectPosition) : (c.x <= .10 && c.y >= .90);
            if (self.mode == Calibrating && NSProcessInfo.processInfo.systemUptime < acceptAfter) s.cancelled=YES;
            self.strokes[identity] = s;
            const SystemKey *control=s.key ? systemKey(s.key->code) : NULL;
            if (self.mode==Typing && (!control || control->repeats) && !s.corner && s.key && s.key->code>=0 &&
                s.key->code!=57 && !modifier(s.key->code)) {
                [self trackHeldKey:s];
            }
            if (s.key && self.mode == Preview) {
                NSArray *pair=self.profile[@"keys"][[@(s.key->code) stringValue]];
                NSString *name=pair.firstObject ?: @(control ? control->name : s.key->label);
                if (self.profile && s.key->code==57) name=@"Input";
                self.item.button.title=[@"TK · " stringByAppendingString:(s.corner ? @"TouchKeys On/Off" : name)];
            }
        }
        double travel = hypot(c.x-s.x,c.y-s.y);
        if (travel > (s.corner ? .035 : .025) || (self.mode != Calibrating && s.key && keyAt(point.x,point.y) != s.key)) s.cancelled = YES;
        if (s.cancelled && self.repeatTimer.userInfo==s) [self stopRepeating];
        if (c.phase == 5) continue;
        [active addObject:identity];
        if (s.key) hasKeyboard = YES; else hasPointer = YES;
    }
    // Capture overlap before processing releases. Each key keeps its Shift
    // flag even if the two fingers lift in different frames.
    if (self.mode == Typing && active.count >= 2) {
        BOOL hasKey = NO, hasShift = NO;
        for (NSNumber *identity in active) {
            Stroke *stroke = self.strokes[identity];
            if (stroke.cancelled || !stroke.key || stroke.key->code < 0) continue;
            CGEventFlags flag = modifier(stroke.key->code);
            if (flag == kCGEventFlagMaskShift) hasShift = YES;
            if (!flag) hasKey = YES;
        }
        if (hasKey && hasShift) {
            for (NSNumber *identity in active) {
                Stroke *stroke = self.strokes[identity];
                if (stroke.cancelled || !stroke.key || stroke.key->code < 0) continue;
                CGEventFlags flag = modifier(stroke.key->code);
                if (flag == kCGEventFlagMaskShift) stroke.usedAsShift = YES;
                if (!flag) stroke.shifted = YES;
            }
        }
    }
    if (self.mode == Calibrating && self.strokes.count > 1)
        for (Stroke *s in self.strokes.allValues) s.cancelled=YES;
    if (self.mode == Typing && self.keyboardOnly && !hasPointer && !hasKeyboard)
        self.blockUntil = NSProcessInfo.processInfo.systemUptime + .07;
    if (hasPointer) self.blockUntil = 0;
    self.keyboardOnly = hasKeyboard && !hasPointer;
    for (NSNumber *identity in self.strokes.allKeys) {
        if ([active containsObject:identity]) continue;
        Stroke *s = self.strokes[identity];
        [self.strokes removeObjectForKey:identity];
        if (self.repeatTimer.userInfo==s) [self stopRepeating];
        if (s.cancelled || s.usedAsShift || s.repeated) continue;
        if (self.mode == Calibrating) {
            if (time-s.started <= .65) [self recordSample:(TKPoint){s.x,s.y - (self.keyboardOnTop ? .5 : 0)}];
            continue;
        }
        if (s.corner && time-s.started >= .65) { [self toggle:nil]; continue; }
        if (self.mode != Typing || !s.key) continue;
        int code = s.key->code;
        if (s.corner) continue;
        CGEventFlags flag = modifier(code);
        if ((flag || code==57) && time-s.started > .45) continue;
        if (flag) {
            self.modifiers ^= flag;
            self.item.button.title = self.modifiers ? @"TK On ⇧·" : @"TK On";
        } else {
            CGEventFlags flags = self.modifiers;
            if (s.shifted) flags |= kCGEventFlagMaskShift;
            [self sendKey:(code == 57 ? 49 : code) flags:(code == 57 ? kCGEventFlagMaskControl : flags)];
            self.modifiers = 0;
            self.item.button.title = @"TK On";
        }
    }
}
- (void)applicationWillTerminate:(NSNotification *)notification { [self stopRepeating]; stopTrackpad(); }
@end
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        controller = [Controller new];
        app.delegate = controller;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        [app run];
    }
    return 0;
}
