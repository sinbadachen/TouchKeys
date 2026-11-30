#import <Foundation/Foundation.h>
#include <IOKit/hidsystem/ev_keymap.h>
#import <CoreText/CoreText.h>
#import <CoreGraphics/CoreGraphics.h>
#import "../Sources/Layout.h"

static const CGFloat mm = 72/25.4;
static void label(CGContextRef c, NSString *text, CGFloat x, CGFloat y, CGFloat size, BOOL centered) {
    CTFontRef font=CTFontCreateWithName(CFSTR("PingFangTC-Medium"),size,NULL);
    NSDictionary *style=@{(__bridge id)kCTFontAttributeName:(__bridge id)font};
    NSAttributedString *string=[[NSAttributedString alloc] initWithString:text attributes:style];
    CTLineRef line=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)string);
    CGFloat ascent,descent;
    double width=CTLineGetTypographicBounds(line,&ascent,&descent,NULL);
    CGContextSetTextPosition(c,centered ? x-width/2 : x,y-(ascent-descent)/2);
    CTLineDraw(line,c);
    CFRelease(line);
    CFRelease(font);
}
static void line(CGContextRef c, CGFloat x, CGFloat y, CGFloat xx, CGFloat yy) {
    CGContextMoveToPoint(c,x,y); CGContextAddLineToPoint(c,xx,yy); CGContextStrokePath(c);
}
static void triangle(CGContextRef c, CGFloat x, CGFloat direction) {
    CGContextMoveToPoint(c,x,-3);
    CGContextAddLineToPoint(c,x+direction*4.5,0);
    CGContextAddLineToPoint(c,x,3);
    CGContextClosePath(c);
    CGContextFillPath(c);
}
static void controlSymbol(CGContextRef c, const SystemKey *key, CGFloat x, CGFloat y) {
    CGContextSaveGState(c);
    CGContextTranslateCTM(c,x,y);
    CGContextSetLineWidth(c,.65);
    switch (key->action) {
        case NX_KEYTYPE_BRIGHTNESS_DOWN:
        case NX_KEYTYPE_BRIGHTNESS_UP:
            if (key->action==NX_KEYTYPE_BRIGHTNESS_DOWN) CGContextScaleCTM(c,.75,.75);
            CGContextStrokeEllipseInRect(c,CGRectMake(-2,-2,4,4));
            for (int i=0;i<8;i++) { line(c,0,3,0,4.5); CGContextRotateCTM(c,M_PI/4); }
            break;
        case OpenMissionControl:
            CGContextStrokeRect(c,CGRectMake(-5,-2,4,3));
            CGContextStrokeRect(c,CGRectMake(-1,1,5,3));
            CGContextStrokeRect(c,CGRectMake(1,-4,4,3));
            break;
        case OpenLaunchpad:
            for (int i=0;i<6;i++) CGContextStrokeRect(c,CGRectMake(-4.5+(i%3)*3.4,-3+(i/3)*3.4,2.4,2.4));
            break;
        case NX_KEYTYPE_PREVIOUS:
        case NX_KEYTYPE_NEXT: {
            int d=key->action==NX_KEYTYPE_NEXT ? 1 : -1;
            triangle(c,-4.5*d,d); triangle(c,.3*d,d); break;
        }
        case NX_KEYTYPE_PLAY:
            triangle(c,-4.5,1);
            CGContextFillRect(c,CGRectMake(1,-3,1.3,6));
            CGContextFillRect(c,CGRectMake(3.5,-3,1.3,6));
            break;
        case NX_KEYTYPE_MUTE:
        case NX_KEYTYPE_SOUND_DOWN:
        case NX_KEYTYPE_SOUND_UP:
            CGContextMoveToPoint(c,-5,-1.4); CGContextAddLineToPoint(c,-3,-1.4);
            CGContextAddLineToPoint(c,0,-3.7); CGContextAddLineToPoint(c,0,3.7);
            CGContextAddLineToPoint(c,-3,1.4); CGContextAddLineToPoint(c,-5,1.4);
            CGContextClosePath(c); CGContextStrokePath(c);
            if (key->action!=NX_KEYTYPE_MUTE) {
                CGContextAddArc(c,0,0,2.5,-.75,.75,0); CGContextStrokePath(c);
            }
            if (key->action==NX_KEYTYPE_SOUND_UP) {
                CGContextAddArc(c,0,0,4.5,-.75,.75,0); CGContextStrokePath(c);
            }
            break;
        case NX_KEYTYPE_EJECT:
            CGContextMoveToPoint(c,-4,-.5); CGContextAddLineToPoint(c,0,3.5);
            CGContextAddLineToPoint(c,4,-.5); CGContextClosePath(c); CGContextFillPath(c);
            line(c,-4,-2.5,4,-2.5); break;
    }
    CGContextRestoreGState(c);
}
// Positions in millimetres, traced relative to the 160 mm face in IMG_5452.
static void wrapPattern(CGContextRef c, CGFloat x, CGFloat y) {
    const CGFloat h=114.9, radius=5;
    CGContextSaveGState(c);
    CGContextTranslateCTM(c,x,y);
    CGContextScaleCTM(c,mm,mm);
    CGContextSetLineWidth(c,.34);
    CGContextMoveToPoint(c,radius,0);
    const CGPoint front[]={{13,0},{15,-24},{141,-24},{143,0},{155,0}};
    for (size_t i=0;i<sizeof(front)/sizeof(*front);i++)
        CGContextAddLineToPoint(c,front[i].x,front[i].y);
    CGContextAddArcToPoint(c,160,0,160,radius,radius);
    const CGPoint right[]={{160,10},{185,26},{185,87},{160,100},{160,h-radius}};
    for (size_t i=0;i<sizeof(right)/sizeof(*right);i++)
        CGContextAddLineToPoint(c,right[i].x,right[i].y);
    CGContextAddArcToPoint(c,160,h,155,h,radius);
    const CGPoint rear[]={{137,h},{136,h+25},{90,h+25},{85,h},
                          {79,h},{73,h+25},{16,h+25},{16,h},{5,h}};
    for (size_t i=0;i<sizeof(rear)/sizeof(*rear);i++)
        CGContextAddLineToPoint(c,rear[i].x,rear[i].y);
    CGContextAddArcToPoint(c,0,h,0,h-radius,radius);
    const CGPoint left[]={{0,107},{-28,80},{-28,36},{0,10},{0,5}};
    for (size_t i=0;i<sizeof(left)/sizeof(*left);i++)
        CGContextAddLineToPoint(c,left[i].x,left[i].y);
    CGContextAddArcToPoint(c,0,0,radius,0,radius);
    CGContextClosePath(c);
    CGContextStrokePath(c);

    // First crease at the glass edge; second crease returns under the case.
    const CGFloat dash[]={1.8,1.1};
    CGContextSetLineDash(c,0,dash,2);
    CGContextSetLineWidth(c,.23);
    line(c,13,0,143,0); line(c,13+2*5./24,-5,143-2*5./24,-5);
    line(c,16,h,79,h); line(c,16,h+10,79-6*10./25,h+10);
    line(c,85,h,137,h); line(c,87,h+10,137-10./25,h+10);
    line(c,0,10,0,107); line(c,-5,10+26*5./28,-10,107-27*10./28);
    line(c,160,10,160,100); line(c,165,10+16*5./25,170,100-13*10./25);
    CGContextRestoreGState(c);
}
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if ((argc!=3 && argc!=4) || (strcmp(argv[2],"1") && strcmp(argv[2],"2"))) return 1;
        NSDictionary *profile=nil;
        if (argc==4) {
            NSData *data=[NSData dataWithContentsOfFile:@(argv[3])];
            profile=data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
            if ([profile[@"keys"] count]!=47) return 1;
        }
        BOOL onTop=strcmp(argv[2],"2")==0;
        NSURL *url=[NSURL fileURLWithPath:@(argv[1])];
        CGRect page=CGRectMake(0,0,792,612);
        CGContextRef c=CGPDFContextCreateWithURL((__bridge CFURLRef)url,&page,NULL);
        if (!c) return 1;
        CGPDFContextBeginPage(c,NULL);
        CGContextSetGrayFillColor(c,1,1);
        CGContextFillRect(c,page);
        CGContextSetGrayFillColor(c,0,1);
        CGFloat w=160*mm,h=114.9*mm,x=(792-w)/2,y=152;
        label(c,onTop ? @"TouchKeys · Layout 2" : @"TouchKeys · Layout 1",x,583,20,NO);
        NSString *language=profile ? [NSString stringWithFormat:@"%@ · %@  /  ",profile[@"language"],profile[@"inputName"]] : @"";
        label(c,[language stringByAppendingString:@"Magic Trackpad 2   /   160 × 114.9 mm"],x,563,9,NO);
        label(c,@"After fitting, choose Calibrate printed layout… and tap dots 1–4.",485,582,9,NO);
        label(c,@"Hold either Shift and tap a key for its upper symbol.",485,567,9,NO);
        CGContextSetLineWidth(c,.65);
        CGPathRef outline=CGPathCreateWithRoundedRect(CGRectMake(x,y,w,h),5*mm,5*mm,NULL);
        wrapPattern(c,x,y);
        CGContextSaveGState(c);
        CGContextAddPath(c,outline); CGContextClip(c);
        // Keep key outlines from overprinting the dashed folds at the face edges.
        CGContextClipToRect(c,CGRectInset(CGRectMake(x,y,w,h),.4,.4));
        CGPathRelease(outline);
        CGContextSetLineWidth(c,.35);
        if (!onTop) {
            CGContextStrokeRect(c,CGRectMake(x,y+.9*h,.1*w,.1*h));
            label(c,@"TouchKeys",x+.05*w,y+.95*h+4.5,7,YES);
            label(c,@"On/Off",x+.05*w,y+.95*h-4.5,7,YES);
        }
        label(c,@"Cursor control",x+w/2,y+(onTop ? .25 : .75)*h,11,YES);
        if ([profile[@"language"] isEqual:@"Japanese"])
            label(c,@"Romaji: ka → か     shi → し     nihon → にほん",x+w/2,y+(onTop ? .25 : .75)*h-16,9,YES);
        NSDictionary *shortNames=@{@"Backslash":@"\\",@"Right":@"→",@"Left":@"←",@"Up":@"↑",@"Down":@"↓",@"Control":@"Ctrl",@"Command":@"⌘",@"Option":@"⌥"};
        NSArray *legends=@[@"", @"· ㄅ ㄉ ˇ ˋ ㄓ ˊ ˙ ㄚ ㄞ ㄢ ㄦ", @"ㄆ手 ㄊ田 ㄍ水 ㄐ口 ㄔ廿 ㄗ卜 ㄧ山 ㄛ戈 ㄟ人 ㄣ心", @"ㄇ日 ㄋ尸 ㄎ木 ㄑ火 ㄕ土 ㄘ竹 ㄨ十 ㄜ大 ㄠ中 ㄤ", @"ㄈ重 ㄌ難 ㄏ金 ㄒ女 ㄖ月 ㄙ弓 ㄩ一 ㄝ ㄡ ㄥ"];
        NSString *numberRowShift=@"~!@#$%^&*()_+";
        NSDictionary *punctuation=@{@"[":@"{", @"]":@"}", @"Backslash":@"|", @";":@":",
                                    @"'":@"\"", @",":@"<", @".":@">", @"/":@"?"};
        NSDictionary *cornerQuotes=@{@"[":@[@"『",@"「"], @"]":@[@"』",@"」"]};
        for (int row=0;row<6;row++) {
            KeyRect r;
            const Key *key;
            for (int col=0;(key=keyInRow(row,col,&r));col++) {
                CGRect box=CGRectMake(x+r.x*w,y+(r.y+(onTop ? .5 : 0))*h,r.w*w,r.h*h);
                CGContextStrokeRect(c,box);
                CGFloat cx=CGRectGetMidX(box),cy=CGRectGetMidY(box);
                if (onTop && key->code == EjectPosition) {
                    label(c,@"TouchKeys",cx-1,cy+3.5,5.8,YES);
                    label(c,@"On/Off",cx,cy-4.5,7,YES);
                    continue;
                }
                NSString *name=@(key->label);
                if (profile && key->code==57) name=@"Input";
                NSArray *pair=profile[@"keys"][[@(key->code) stringValue]];
                if (pair) {
                    NSString *base=pair[0], *upper=pair[1];
                    BOOL two=upper.length && ![base isEqual:upper];
                    for (int i=0;i<(two ? 2 : 1);i++) {
                        NSString *legend=i ? upper : base;
                        if (legend.length && [NSCharacterSet.nonBaseCharacterSet characterIsMember:[legend characterAtIndex:0]])
                            legend=[@"◌" stringByAppendingString:legend];
                        label(c,legend,cx,cy+(two ? (i ? 5 : -5) : 0),8,YES);
                    }
                    continue;
                }
                NSString *extra=nil;
                if (!profile && row>0 && row<5) {
                    NSArray *items=[legends[row] componentsSeparatedByString:@" "];
                    int i=col-(row==1 ? 0 : 1);
                    if (i>=0 && i<(int)items.count) extra=items[i];
                }
                NSString *shift=punctuation[name];
                if (row==1 && (NSUInteger)col<numberRowShift.length)
                    shift=[numberRowShift substringWithRange:NSMakeRange(col,1)];
                if (shift) {
                    CGFloat left=cx-CGRectGetWidth(box)*.23;
                    label(c,shift,left,cy+5,8,YES);
                    label(c,shortNames[name] ?: name,left,cy-5,8,YES);
                    CGFloat right=cx+CGRectGetWidth(box)*.23;
                    NSArray *quotes=cornerQuotes[name];
                    if (quotes) {
                        label(c,quotes[0],right,cy+5,7.5,YES);
                        label(c,quotes[1],right,cy-5,7.5,YES);
                    } else if (extra || [name isEqual:@"Backslash"]) {
                        label(c,extra ?: @"、",right,cy,7.5,YES);
                    }
                    continue;
                }
                int marker=-1;
                for (int i=0;i<targetCount;i++) if (key==targetKey(i)) marker=i;
                if (marker>=0) {
                    CGContextFillEllipseInRect(c,CGRectMake(cx-1.5,cy-1.5,3,3));
                    label(c,[NSString stringWithFormat:@"%d",marker+1],cx+5,cy,6,YES);
                }
                const SystemKey *control=systemKey(key->code);
                if (control) {
                    controlSymbol(c,control,cx,cy+7);
                    label(c,name,cx,cy-7,6,YES);
                    continue;
                }
                label(c,shortNames[name] ?: name,cx,cy+(extra||marker>=0 ? 5 : 0),7.5,YES);
                if (extra) label(c,extra,cx,cy-5,7,YES);
            }
        }
        CGContextRestoreGState(c);
        line(c,66,60,93,60);
        label(c,@"Cut outer perimeter",101,60,9,NO);
        CGContextSaveGState(c);
        CGFloat dash[]={1.8*mm,1.1*mm};
        CGContextSetLineDash(c,0,dash,2);
        line(c,220,60,247,60);
        CGContextRestoreGState(c);
        label(c,@"Fold back",255,60,9,NO);
        label(c,@"Print landscape at 100%. Check the 50 mm line before cutting.",66,43,9,NO);
        label(c,@"Align the face on the glass. Fold each tab down at the first dashed line, then under at the second.",66,28,9,NO);
        line(c,567,47,567+50*mm,47);
        line(c,567,43,567,51); line(c,567+50*mm,43,567+50*mm,51);
        label(c,@"50 mm",567+25*mm,34,9,YES);
        CGPDFContextEndPage(c);
        CGPDFContextClose(c);
        CGContextRelease(c);
        return 0;
    }
}
