#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static UIWindow *overlayWindow = nil;

static void createOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (overlayWindow) return;
        
        overlayWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 120, [UIScreen mainScreen].bounds.size.width, 80)];
        overlayWindow.windowLevel = UIWindowLevelAlert + 2;
        overlayWindow.backgroundColor = [UIColor clearColor];
        overlayWindow.userInteractionEnabled = NO;
        
        CATextLayer *textLayer = [CATextLayer layer];
        textLayer.frame = overlayWindow.bounds;
        textLayer.string = @"minhtruong ios";
        textLayer.fontSize = 36;
        textLayer.alignmentMode = kCAAlignmentCenter;
        textLayer.contentsScale = [UIScreen mainScreen].scale;
        
        UIFont *font = [UIFont boldSystemFontOfSize:36];
        CGFontRef fontRef = CGFontCreateWithFontName((__bridge CFStringRef)font.fontName);
        textLayer.font = fontRef;
        
        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.frame = overlayWindow.bounds;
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
        
        [overlayWindow.layer addSublayer:textLayer];
        overlayWindow.hidden = NO;
    });
}

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    createOverlay();
}

%end
