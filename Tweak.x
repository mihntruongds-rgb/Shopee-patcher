#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// Use Logos to hook safely without libsubstrate
%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig; // Call original
    
    // Delay the UI setup to ensure the app is fully loaded
    dispatch_async(dispatch_get_main_queue(), ^{
        static BOOL hasRun = NO;
        if (hasRun) return;
        hasRun = YES;
        
        @try {
            UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 100, [UIScreen mainScreen].bounds.size.width, 60)];
            w.windowLevel = UIWindowLevelAlert + 1;
            w.backgroundColor = [UIColor clearColor];
            w.userInteractionEnabled = NO;
            
            UILabel *lbl = [[UILabel alloc] initWithFrame:w.bounds];
            lbl.text = @"minhtruong ios";
            lbl.textColor = [UIColor whiteColor];
            lbl.font = [UIFont boldSystemFontOfSize:30];
            lbl.textAlignment = NSTextAlignmentCenter;
            
            [w addSubview:lbl];
            w.hidden = NO;
        } @catch (NSException *e) {}
    });
}

%end
