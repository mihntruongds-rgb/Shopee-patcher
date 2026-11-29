#import <UIKit/UIKit.h>
#import <substrate.h>

static UIWindow *overlayWindow = nil;

__attribute__((constructor))
static void init() {
    dispatch_async(dispatch_get_main_queue(), ^{
        overlayWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 80, [UIScreen mainScreen].bounds.size.width, 60)];
        overlayWindow.windowLevel = UIWindowLevelAlert + 1;
        overlayWindow.backgroundColor = [UIColor clearColor];
        overlayWindow.userInteractionEnabled = NO;
        
        UILabel *glowLabel = [[UILabel alloc] initWithFrame:overlayWindow.bounds];
        glowLabel.text = @"mihntruong ios";
        glowLabel.textColor = [UIColor whiteColor];
        glowLabel.font = [UIFont boldSystemFontOfSize:24];
        glowLabel.textAlignment = NSTextAlignmentCenter;
        glowLabel.layer.shadowColor = [UIColor whiteColor].CGColor;
        glowLabel.layer.shadowOffset = CGSizeZero;
        glowLabel.layer.shadowOpacity = 1.0;
        glowLabel.layer.shadowRadius = 10.0;
        
        [overlayWindow addSubview:glowLabel];
        overlayWindow.hidden = NO;
    });
}
