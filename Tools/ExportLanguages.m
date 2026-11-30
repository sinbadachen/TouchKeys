// Regenerate the printable ANSI legends from Apple's installed keyboard layouts.
// clang -fobjc-arc Tools/ExportLanguages.m Sources/Layout.c -framework Carbon -framework Foundation -o build/export-languages
#import <Foundation/Foundation.h>
#import <Carbon/Carbon.h>
#import "../Sources/Layout.h"

int main(void) {
    @autoreleasepool {
        NSArray *specs=@[
            @[@"Japanese", @"日本語", @"Romaji", @"US", @"com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese"],
            @[@"Korean", @"한국어", @"2-Set Korean", @"2SetHangul", @"com.apple.inputmethod.Korean.2SetKorean"],
            @[@"Thai", @"ไทย", @"Thai", @"Thai"],
            @[@"Hindi", @"हिन्दी", @"Hindi – Standard", @"Devanagari"],
            @[@"Spanish", @"Español", @"Spanish", @"Spanish-ISO"],
            @[@"Arabic", @"العربية", @"Arabic", @"Arabic"],
            @[@"French", @"Français", @"French", @"French"],
            @[@"Bengali", @"বাংলা", @"Bangla – Standard", @"Bangla"]
        ];
        for (NSArray *spec in specs) {
            NSString *layoutID=[@"com.apple.keylayout." stringByAppendingString:spec[3]];
            NSDictionary *filter=@{(__bridge id)kTISPropertyInputSourceID:layoutID};
            NSArray *layouts=CFBridgingRelease(TISCreateInputSourceList((__bridge CFDictionaryRef)filter,true));
            if (!layouts.count) { NSLog(@"Missing %@",layoutID); return 1; }
            NSData *data=(__bridge NSData *)TISGetInputSourceProperty((__bridge TISInputSourceRef)layouts[0],kTISPropertyUnicodeKeyLayoutData);
            if (!data.length) return 1;
            NSMutableDictionary *keys=[NSMutableDictionary dictionary];
            for (int row=1;row<=4;row++) {
                KeyRect rect;
                const Key *key;
                for (int col=0;(key=keyInRow(row,col,&rect));col++) {
                    int code=key->code;
                    if (code>50 || code==36 || code==48) continue;
                    NSMutableArray *pair=[NSMutableArray array];
                    for (int shifted=0;shifted<=1;shifted++) {
                        UInt32 dead=0;
                        UniChar chars[32];
                        UniCharCount n=0;
                        OSStatus err=UCKeyTranslate(data.bytes,code,kUCKeyActionDown,shifted ? shiftKey>>8 : 0,
                            gestaltThirdPartyANSIKbd,kUCKeyTranslateNoDeadKeysMask,&dead,32,&n,chars);
                        if (err) return 1;
                        NSString *s=[NSString stringWithCharacters:chars length:n];
                        [pair addObject:[s stringByTrimmingCharactersInSet:NSCharacterSet.controlCharacterSet]];
                    }
                    keys[[@(code) stringValue]]=pair;
                }
            }
            NSDictionary *profile=@{@"language":spec[0],@"nativeName":spec[1],@"inputName":spec[2],
                @"sourceID":spec.count==5 ? spec[4] : layoutID,@"keys":keys};
            NSData *json=[NSJSONSerialization dataWithJSONObject:profile options:NSJSONWritingPrettyPrinted|NSJSONWritingSortedKeys error:NULL];
            if (![json writeToFile:[NSString stringWithFormat:@"Languages/%@.json",spec[0]] atomically:YES]) return 1;
        }
    }
}
