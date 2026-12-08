#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

// Manual hooking without substrate.h
static IMP (*original_viewDidAppear)(id, SEL, BOOL);

static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    // Call original
    if (original_viewDidAppear) {
        original_viewDidAppear(self, _cmd, animated);
    }
    
    // Overlay logic
    dispatch_async(dispatch_get_main_queue(), ^{
        static BOOL created = NO;
        if (created) return;
        created = YES;
        
        @try {
            UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 120, [UIScreen mainScreen].bounds.size.width, 80)];
            w.windowLevel = UIWindowLevelAlert + 2;
            w.backgroundColor = [UIColor clearColor];
            w.userInteractionEnabled = NO;
            
            CATextLayer *textLayer = [CATextLayer layer];
            textLayer.frame = w.bounds;
            textLayer.string = @"minhtruong ios";
            textLayer.fontSize = 36;
            textLayer.alignmentMode = kCAAlignmentCenter;
            textLayer.contentsScale = [UIScreen mainScreen].scale;
            
            UIFont *font = [UIFont boldSystemFontOfSize:36];
            CGFontRef fontRef = CGFontCreateWithFontName((__bridge CFStringRef)font.fontName);
            textLayer.font = fontRef;
            
            CAGradientLayer *gradient = [CAGradientLayer layer];
            gradient.frame = w.bounds;
            gradient.colors = @[
                (id)[UIColor whiteColor].CGColor,
                (id)[UIColor cyanColor].CGColor,
                (id)[UIColor whiteColor].CGColor,
                (id)[UIColor purpleColor].CGColor,
                (id)[UIColor whiteColor].CGColor
            ];
            gradient.locations = @[@0.0, @0.25, @0.5, @0.75, @1.0];
            
            CABasicAnimation *wave = [CABasicAnimation animationWithKeyPath:@"locations"];
            wave.fromValue = @[@0.0, @0.25, @0.5, @0.75, @1.0];
            wave.toValue = @[@-0.5, @0.0, @0.25, @0.5, @0.75];
            wave.duration = 2.0;
            wave.repeatCount = HUGE_VALF;
            [gradient addAnimation:wave forKey:@"wave"];
            
            textLayer.mask = gradient;
            textLayer.shadowColor = [UIColor cyanColor].CGColor;
            textLayer.shadowRadius = 15.0;
            textLayer.shadowOpacity = 1.0;
            textLayer.shadowOffset = CGSizeZero;
            
            [w.layer addSublayer:textLayer];
            w.hidden = NO;
        } @catch (NSException *e) {}
    });
}

__attribute__((constructor))
static void init() {
    Class vcClass = [UIViewController class];
    Method m = class_getInstanceMethod(vcClass, @selector(viewDidAppear:));
    if (m) {
        original_viewDidAppear = (IMP)method_setImplementation(m, (IMP)new_viewDidAppear);
    }
}
