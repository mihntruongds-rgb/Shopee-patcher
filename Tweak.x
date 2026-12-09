#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <substrate.h>

// ============================================================
// 1. BLOCK BLAST MODS (PlayerPrefs)
// ============================================================
// Block Blast saves data using Unity's PlayerPrefs. We hook the native iOS UserDefaults to spoof it.

static id (*orig_objectForKey)(id, SEL, NSString *);
static id new_objectForKey(id self, SEL _cmd, NSString *key) {
    @try {
        // Spoof Coins
        if ([key containsString:@"Coin"] || [key containsString:@"coin"] || [key containsString:@"Currency"]) {
            return @(9999999);
        }
        // Spoof Hints
        if ([key containsString:@"Hint"] || [key containsString:@"hint"]) {
            return @(999);
        }
        // Spoof High Score
        if ([key containsString:@"HighScore"] || [key containsString:@"BestScore"]) {
            return @(9999999);
        }
    } @catch (NSException *e) {}
    
    return orig_objectForKey(self, _cmd, key);
}

static NSInteger (*orig_integerForKey)(id, SEL, NSString *);
static NSInteger new_integerForKey(id self, SEL _cmd, NSString *key) {
    @try {
        if ([key containsString:@"Coin"] || [key containsString:@"coin"] || [key containsString:@"Currency"]) {
            return 9999999;
        }
        if ([key containsString:@"Hint"] || [key containsString:@"hint"]) {
            return 999;
        }
        if ([key containsString:@"HighScore"] || [key containsString:@"BestScore"]) {
            return 9999999;
        }
    } @catch (NSException *e) {}
    
    return orig_integerForKey(self, _cmd, key);
}

// ============================================================
// 2. OVERLAY (minhtruong ios)
// ============================================================
static void showOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            static BOOL created = NO;
            if (created) return;
            created = YES;
            
            UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 100, [UIScreen mainScreen].bounds.size.width, 60)];
            w.windowLevel = UIWindowLevelAlert + 1;
            w.backgroundColor = [UIColor clearColor];
            w.userInteractionEnabled = NO;
            
            UILabel *lbl = [[UILabel alloc] initWithFrame:w.bounds];
            lbl.text = @"minhtruong ios";
            lbl.textColor = [UIColor whiteColor];
            lbl.font = [UIFont fontWithName:@"SFProRounded-Bold" size:28] ?: [UIFont boldSystemFontOfSize:28];
            lbl.textAlignment = NSTextAlignmentCenter;
            lbl.layer.shadowColor = [UIColor cyanColor].CGColor;
            lbl.layer.shadowRadius = 10.0;
            lbl.layer.shadowOpacity = 1.0;
            lbl.layer.shadowOffset = CGSizeZero;
            
            [w addSubview:lbl];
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
// 3. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    @try {
        // Hook UserDefaults (PlayerPrefs)
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            MSHookMessageEx(userDefaultsClass, @selector(objectForKey:), (IMP)&new_objectForKey, (IMP*)&orig_objectForKey);
            MSHookMessageEx(userDefaultsClass, @selector(integerForKey:), (IMP)&new_integerForKey, (IMP*)&orig_integerForKey);
        }
        
        // UI Hook
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
    } @catch (NSException *e) {}
}
