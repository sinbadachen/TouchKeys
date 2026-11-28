#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import "Trackpad.h"
#import "Layout.h"

typedef NS_ENUM(int, Mode) { Off, Preview, Typing };
@interface Stroke : NSObject
@property double x, y, started;
@property const Key *key;
@property BOOL corner, cancelled;
@end
@implementation Stroke
@end

@interface Controller : NSObject <NSApplicationDelegate>
@property NSStatusItem *item;
@property NSMenuItem *feedback, *switchItem, *previewItem;
@property NSMutableDictionary<NSNumber *,Stroke *> *strokes;
@property (nonatomic) Mode mode;
@property BOOL available, lowerOnly;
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
        (controller.lowerOnly || NSProcessInfo.processInfo.systemUptime < controller.blockUntil);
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
- (void)postKey:(int)code flags:(CGEventFlags)flags {
    CGEventRef down = CGEventCreateKeyboardEvent(NULL,code,true);
    CGEventRef up = CGEventCreateKeyboardEvent(NULL,code,false);
    if (down && up) {
        flags |= CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState);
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
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.strokes = [NSMutableDictionary dictionary];
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    self.item.menu = [NSMenu new];
    self.feedback = [self add:@"Ready" action:nil];
    self.switchItem = [self add:@"Enable typing" action:@selector(toggle:)];
    self.previewItem = [self add:@"Preview touches" action:@selector(preview:)];
    [self add:@"Quit" action:@selector(quit:)];
    self.available = startTrackpad(receiveFrame);
    [self setMode:Off];
    if (!self.available) self.feedback.title = @"Trackpad unavailable • reconnect and relaunch";
}
- (void)setMode:(Mode)mode {
    _mode = mode;
    self.lowerOnly = NO;
    self.blockUntil = 0;
    self.modifiers = 0;
    for (Stroke *s in self.strokes.allValues) s.cancelled = YES;
    self.item.button.title = @[@"TK Off",@"TK Preview",@"TK On"][mode];
    self.switchItem.title = mode == Typing ? @"Disable typing" : @"Enable typing";
    self.previewItem.title = mode == Preview ? @"End preview" : @"Preview touches";
}
- (void)quit:(id)sender { [NSApp terminate:self]; }
- (void)preview:(id)sender { if (self.available) [self setMode:self.mode == Preview ? Off : Preview]; }
- (void)toggle:(id)sender {
    if (!self.available) return;
    if (self.mode == Typing) { [self setMode:Off]; return; }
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
    self.feedback.title = @"Tap a key in the lower half";
    [self setMode:Typing];
}
- (void)frame:(const Contact *)contacts count:(size_t)count time:(double)time {
    NSMutableSet *active = [NSMutableSet set];
    BOOL upper = NO, lower = NO;
    for (size_t i=0; i<count; ++i) {
        Contact c = contacts[i];
        if (c.phase < 3 || c.phase > 5) continue;
        NSNumber *identity = @(c.path);
        Stroke *s = self.strokes[identity];
        if (c.phase == 5 && !s) continue;
        if (!s) {
            s = [Stroke new];
            s.x=c.x; s.y=c.y; s.started=time;
            s.corner = c.x <= .10 && c.y >= .90;
            s.key = keyAt(c.x,c.y);
            self.strokes[identity] = s;
            if (s.key && self.mode == Preview) {
                self.item.button.title = [@"TK · " stringByAppendingString:@(s.key->label)];
            }
        }
        double travel = hypot(c.x-s.x,c.y-s.y);
        if (travel > (s.corner ? .035 : .025) || (s.key && keyAt(c.x,c.y) != s.key)) s.cancelled = YES;
        if (c.phase == 5) continue;
        [active addObject:identity];
        if (s.y < .5) lower = YES; else upper = YES;
    }
    if (self.mode == Typing && self.lowerOnly && !upper && !lower)
        self.blockUntil = NSProcessInfo.processInfo.systemUptime + .07;
    if (upper) self.blockUntil = 0;
    self.lowerOnly = lower && !upper;
    for (NSNumber *identity in self.strokes.allKeys) {
        if ([active containsObject:identity]) continue;
        Stroke *s = self.strokes[identity];
        [self.strokes removeObjectForKey:identity];
        if (s.cancelled) continue;
        if (s.corner && time-s.started >= .65) { [self toggle:nil]; continue; }
        if (self.mode != Typing || !s.key || time-s.started > .45) continue;
        int code = s.key->code;
        if (code < 0) continue;
        CGEventFlags flag = modifier(code);
        if (flag) {
            self.modifiers ^= flag;
            self.item.button.title = self.modifiers ? @"TK On ⇧·" : @"TK On";
        } else {
            [self postKey:(code == 57 ? 49 : code) flags:(code == 57 ? kCGEventFlagMaskControl : self.modifiers)];
            self.modifiers = 0;
            self.item.button.title = @"TK On";
        }
    }
}
- (void)applicationWillTerminate:(NSNotification *)notification { stopTrackpad(); }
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
