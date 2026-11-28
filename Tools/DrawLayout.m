#import <Foundation/Foundation.h>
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
int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc!=2) return 1;
        NSURL *url=[NSURL fileURLWithPath:@(argv[1])];
        CGRect page=CGRectMake(0,0,612,792);
        CGContextRef c=CGPDFContextCreateWithURL((__bridge CFURLRef)url,&page,NULL);
        if (!c) return 1;
        CGPDFContextBeginPage(c,NULL);
        CGContextSetGrayFillColor(c,1,1);
        CGContextFillRect(c,page);
        CGContextSetGrayFillColor(c,0,1);
        CGFloat w=160*mm,h=114.9*mm,x=(612-w)/2,y=330;
        label(c,@"TouchKeys",x,720,24,NO);
        label(c,@"Magic Trackpad 2   /   160 × 114.9 mm",x,694,11,NO);
        CGContextSetLineWidth(c,.65);
        CGPathRef outline=CGPathCreateWithRoundedRect(CGRectMake(x,y,w,h),5*mm,5*mm,NULL);
        CGContextAddPath(c,outline); CGContextStrokePath(c);
        CGContextSaveGState(c);
        CGContextAddPath(c,outline); CGContextClip(c);
        CGPathRelease(outline);
        CGContextSetLineWidth(c,.35);
        CGContextStrokeRect(c,CGRectMake(x,y+.9*h,.1*w,.1*h));
        label(c,@"TouchKeys",x+.05*w,y+.95*h+4.5,7,YES);
        label(c,@"On/Off",x+.05*w,y+.95*h-4.5,7,YES);
        label(c,@"Cursor control",x+w/2,y+.75*h,11,YES);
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
                CGRect box=CGRectMake(x+r.x*w,y+r.y*h,r.w*w,r.h*h);
                CGContextStrokeRect(c,box);
                CGFloat cx=CGRectGetMidX(box),cy=CGRectGetMidY(box);
                NSString *name=@(key->label);
                NSString *extra=nil;
                if (row>0 && row<5) {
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
                label(c,shortNames[name] ?: name,cx,cy+(extra||marker>=0 ? 5 : 0),7.5,YES);
                if (extra) label(c,extra,cx,cy-5,7,YES);
            }
        }
        CGContextRestoreGState(c);
        label(c,@"Print and fit",x,291,14,NO);
        label(c,@"Print at 100% (Actual Size). Measure the line below before cutting.",x,269,10,NO);
        label(c,@"Cut on the outer outline and align the paper with the glass.",x,252,10,NO);
        label(c,@"Choose Calibrate printed layout… and tap each numbered dot in order.",x,235,10,NO);
        label(c,@"Hold either Shift and tap a key to type its upper symbol.",x,218,10,NO);
        line(c,x,192,x+50*mm,192);
        line(c,x,188,x,196); line(c,x+50*mm,188,x+50*mm,196);
        label(c,@"50 mm",x+25*mm,179,9,YES);
        CGPDFContextEndPage(c);
        CGPDFContextClose(c);
        CGContextRelease(c);
        return 0;
    }
}
