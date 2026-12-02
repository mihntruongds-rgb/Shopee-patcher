#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <substrate.h>
#import <sys/ptrace.h>
#import <sys/stat.h>

// ============================================================
// 1. METALLIC WAVE TEXT OVERLAY
// ============================================================
static UIWindow *overlayWindow = nil;

static void createOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (overlayWindow) return;
        
        overlayWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 100, [UIScreen mainScreen].bounds.size.width, 80)];
        overlayWindow.windowLevel = UIWindowLevelAlert + 1;
        overlayWindow.backgroundColor = [UIColor clearColor];
        overlayWindow.userInteractionEnabled = NO;
        
        // Use CATextLayer for safety
        CATextLayer *textLayer = [CATextLayer layer];
        textLayer.frame = overlayWindow.bounds;
        textLayer.string = @"mihntruong ios";
        textLayer.fontSize = 32;
        textLayer.alignmentMode = kCAAlignmentCenter;
        textLayer.contentsScale = [UIScreen mainScreen].scale;
        
        UIFont *font = [UIFont fontWithName:@"SFProRounded-Bold" size:32];
        if (!font) font = [UIFont boldSystemFontOfSize:32];
        CFStringRef fontName = (__bridge CFStringRef)font.fontName;
        CGFontRef fontRef = CGFontCreateWithFontName(fontName);
        textLayer.font = fontRef;
        
        // Metal Gradient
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
        
        // Wave Animation
        CABasicAnimation *wave = [CABasicAnimation animationWithKeyPath:@"locations"];
        wave.fromValue = @[@0.0, @0.25, @0.5, @0.75, @1.0];
        wave.toValue = @[@-0.5, @0.0, @0.25, @0.5, @0.75];
        wave.duration = 2.0;
        wave.repeatCount = HUGE_VALF;
        [gradient addAnimation:wave forKey:@"wave"];
        
        textLayer.mask = gradient;
        
        // Glow
        textLayer.shadowColor = [UIColor cyanColor].CGColor;
        textLayer.shadowRadius = 15.0;
        textLayer.shadowOpacity = 1.0;
        textLayer.shadowOffset = CGSizeZero;
        
        // Anti-Screenshot
        UITextField *secureField = [[UITextField alloc] init];
        secureField.secureTextEntry = YES;
        [overlayWindow addSubview:secureField];
        [secureField becomeFirstResponder];
        
        [overlayWindow.layer addSublayer:textLayer];
        overlayWindow.hidden = NO;
    });
}

// ============================================================
// 2. SAFE HOOKS (Coin & Vouchers)
// ============================================================
static void (*orig_requestAPI)(id, SEL, id, id, id);
static void new_requestAPI(id self, SEL _cmd, id endpoint, id params, id completion) {
    if ([endpoint isKindOfClass:[NSString class]]) {
        NSString *ep = (NSString *)endpoint;
        
        // Voucher Tricker v2
        if ([ep containsString:@"voucher"]) {
            NSMutableDictionary *newParams = [params mutableCopy];
            if (newParams) {
                newParams[@"min_spend"] = @0;
                newParams[@"status"] = @"available";
                orig_requestAPI(self, _cmd, endpoint, newParams, completion);
                return;
            }
        }
        
        // Coin Spam (Check-in & Spin)
        if ([ep containsString:@"checkin"] || [ep containsString:@"spin"]) {
            orig_requestAPI(self, _cmd, endpoint, params, completion);
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                orig_requestAPI(self, _cmd, endpoint, params, completion);
            });
            return;
        }
    }
    orig_requestAPI(self, _cmd, endpoint, params, completion);
}

static void (*orig_setText)(id, SEL, NSString *);
static void new_setText(id self, SEL _cmd, NSString *text) {
    if ([text isKindOfClass:[NSString class]] && ([text containsString:@"Coin"] || [text containsString:@"coin"])) {
        orig_setText(self, _cmd, @"999,999 Coins");
    } else {
        orig_setText(self, _cmd, text);
    }
}

static int (*orig_ptrace)(int, pid_t, caddr_t, int);
static int new_ptrace(int request, pid_t pid, caddr_t addr, int data) { return 0; }

// ============================================================
// 3. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    // 1. Anti-Debug
    MSHookFunction((void *)ptrace, (void *)new_ptrace, (void **)&orig_ptrace);
    
    // 2. Hook API Manager (Null-checked)
    Class apiManager = NSClassFromString(@"SPAPIManager");
    if (apiManager) {
        MSHookMessageEx(apiManager, @selector(requestAPI:params:completion:), (IMP)&new_requestAPI, (IMP*)&orig_requestAPI);
    }
    
    // 3. Hook UILabel for Coin Spoof
    MSHookMessageEx([UILabel class], @selector(setText:), (IMP)&new_setText, (IMP*)&orig_setText);
    
    // 4. Create Overlay
    createOverlay();
}
