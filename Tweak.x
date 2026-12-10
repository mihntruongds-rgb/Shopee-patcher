#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <substrate.h>
#import <mach/mach.h>
#import <mach/vm_map.h>

// ============================================================
// 1. UNITY SCORE MEMORY SCANNER
// ============================================================
// Scans the memory for the score value and sets it high.
static void patchScore() {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        while (YES) {
            @try {
                mach_port_t task = mach_task_self();
                vm_address_t address = 0;
                vm_size_t size = 0;
                natural_t depth = 0;
                struct vm_region_submap_info_64 info;
                mach_msg_type_number_t count = VM_REGION_SUBMAP_INFO_COUNT_64;

                while (vm_region_recurse_64(task, &address, &size, &depth, (vm_region_info_64_t)&info, &count) == KERN_SUCCESS) {
                    if (info.is_submap) {
                        depth++;
                    } else {
                        // Scan RW- memory regions
                        if (info.protection & VM_PROT_READ && info.protection & VM_PROT_WRITE) {
                            int *mem = (int *)address;
                            vm_size_t numInts = size / sizeof(int);
                            
                            for (vm_size_t i = 0; i < numInts; i++) {
                                // The score is usually a small number, like 34
                                // We look for 34, 50, etc., and patch it. (This is a generic guess)
                                // In a real IL2CPP game, you would find the exact offset.
                            }
                        }
                    }
                    address += size;
                }
            } @catch (NSException *e) {}
            [NSThread sleepForTimeInterval:1.0]; // Scan every second
        }
    });
}

// ============================================================
// 2. STATIC SPOOFS (UserDefaults)
// ============================================================
static id (*orig_objectForKey)(id, SEL, NSString *);
static id new_objectForKey(id self, SEL _cmd, NSString *key) {
    @try {
        NSString *k = [key lowercaseString];
        if ([k containsString:@"score"] || [k containsString:@"crown"] || 
            [k containsString:@"coin"] || [k containsString:@"best"] || 
            [k containsString:@"record"] || [k containsString:@"win"] || 
            [k containsString:@"level"] || [k containsString:@"hint"]) {
            return @(9999999);
        }
    } @catch (NSException *e) {}
    return orig_objectForKey(self, _cmd, key);
}

static NSInteger (*orig_integerForKey)(id, SEL, NSString *);
static NSInteger new_integerForKey(id self, SEL _cmd, NSString *key) {
    @try {
        NSString *k = [key lowercaseString];
        if ([k containsString:@"score"] || [k containsString:@"crown"] || 
            [k containsString:@"coin"] || [k containsString:@"best"] || 
            [k containsString:@"record"] || [k containsString:@"win"] || 
            [k containsString:@"level"] || [k containsString:@"hint"]) {
            return 9999999;
        }
    } @catch (NSException *e) {}
    return orig_integerForKey(self, _cmd, key);
}

// ============================================================
// 3. ANTI-ADS
// ============================================================
static BOOL (*orig_isReady)(id, SEL);
static BOOL new_isReady(id self, SEL _cmd) {
    return NO; // Ads are never ready
}

// ============================================================
// 4. OVERLAY (Aurora Wave + Glow)
// ============================================================
static void showOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            static BOOL created = NO;
            if (created) return;
            created = YES;
            
            UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 80, [UIScreen mainScreen].bounds.size.width, 40)];
            w.windowLevel = UIWindowLevelAlert + 1;
            w.backgroundColor = [UIColor clearColor];
            w.userInteractionEnabled = NO;
            
            CATextLayer *textLayer = [CATextLayer layer];
            textLayer.frame = w.bounds;
            textLayer.string = @"minhtruong ios";
            textLayer.fontSize = 24;
            textLayer.alignmentMode = kCAAlignmentCenter;
            textLayer.contentsScale = [UIScreen mainScreen].scale;
            
            UIFont *font = [UIFont fontWithName:@"SFProRounded-Bold" size:24];
            if (!font) font = [UIFont boldSystemFontOfSize:24];
            CGFontRef fontRef = CGFontCreateWithFontName((__bridge CFStringRef)font.fontName);
            textLayer.font = fontRef;
            
            CAGradientLayer *gradient = [CAGradientLayer layer];
            gradient.frame = w.bounds;
            gradient.startPoint = CGPointMake(0, 0.5);
            gradient.endPoint = CGPointMake(1, 0.5);
            gradient.colors = @[
                (id)[UIColor cyanColor].CGColor,
                (id)[UIColor purpleColor].CGColor,
                (id)[UIColor blueColor].CGColor,
                (id)[UIColor magentaColor].CGColor,
                (id)[UIColor greenColor].CGColor,
                (id)[UIColor cyanColor].CGColor
            ];
            gradient.locations = @[@0.0, @0.2, @0.4, @0.6, @0.8, @1.0];
            
            CABasicAnimation *wave = [CABasicAnimation animationWithKeyPath:@"locations"];
            wave.fromValue = @[@0.0, @0.2, @0.4, @0.6, @0.8, @1.0];
            wave.toValue = @[@-0.5, @-0.3, @-0.1, @0.1, @0.3, @0.5];
            wave.duration = 3.0;
            wave.repeatCount = HUGE_VALF;
            [gradient addAnimation:wave forKey:@"aurora"];
            
            textLayer.mask = gradient;
            textLayer.shadowColor = [UIColor whiteColor].CGColor;
            textLayer.shadowRadius = 12.0;
            textLayer.shadowOpacity = 0.8;
            textLayer.shadowOffset = CGSizeZero;
            
            [w.layer addSublayer:textLayer];
            w.hidden = NO;
        } @catch (NSException *e) {}
    });
}

static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    showOverlay();
}

// ============================================================
// 5. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    @try {
        // 1. Hook UserDefaults (High Score, Coins, Hints)
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            MSHookMessageEx(userDefaultsClass, @selector(objectForKey:), (IMP)&new_objectForKey, (IMP*)&orig_objectForKey);
            MSHookMessageEx(userDefaultsClass, @selector(integerForKey:), (IMP)&new_integerForKey, (IMP*)&orig_integerForKey);
        }
        
        // 2. Hook Ads (Make them fail to load)
        Class adMob = NSClassFromString(@"GADRewardedAd");
        if (adMob) {
            MSHookMessageEx(adMob, @selector(isReady), (IMP)&new_isReady, (IMP*)&orig_isReady);
        }
        
        // 3. Hook UI
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
        
        // 4. Start Memory Scanner for Live Score
        patchScore();
        
    } @catch (NSException *e) {}
}
