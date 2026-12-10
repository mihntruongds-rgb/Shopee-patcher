#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <substrate.h>

// ============================================================
// 1. STATIC SPOOFS (UserDefaults)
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
// 2. ANTI-ADS
// ============================================================
static BOOL (*orig_isReady)(id, SEL);
static BOOL new_isReady(id self, SEL _cmd) {
    return NO;
}

// ============================================================
// 3. OVERLAY (Aurora Wave + Glow)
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
// 4. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    @try {
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            MSHookMessageEx(userDefaultsClass, @selector(objectForKey:), (IMP)&new_objectForKey, (IMP*)&orig_objectForKey);
            MSHookMessageEx(userDefaultsClass, @selector(integerForKey:), (IMP)&new_integerForKey, (IMP*)&orig_integerForKey);
        }
        
        Class adMob = NSClassFromString(@"GADRewardedAd");
        if (adMob) {
            MSHookMessageEx(adMob, @selector(isReady), (IMP)&new_isReady, (IMP*)&orig_isReady);
        }
        
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
    } @catch (NSException *e) {}
}
