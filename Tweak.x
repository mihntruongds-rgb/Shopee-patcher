#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <substrate.h>
#import <mach-o/dyld.h>
#import <sys/sysctl.h>

// ============================================================
// 1. OVERLAY (No Auth)
// ============================================================
static void showOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            UIWindow *w = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 100, [UIScreen mainScreen].bounds.size.width, 80)];
            w.windowLevel = UIWindowLevelAlert + 1;
            w.backgroundColor = [UIColor clearColor];
            w.userInteractionEnabled = NO;
            
            UILabel *lbl = [[UILabel alloc] initWithFrame:w.bounds];
            lbl.text = @"mihntruong ios";
            lbl.textColor = [UIColor whiteColor];
            lbl.font = [UIFont boldSystemFontOfSize:30];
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

// ============================================================
// 2. ANTI-CRASH HOOKS (Vouchers & Coins)
// ============================================================
static void (*orig_requestAPI)(id, SEL, id, id, id);
static void new_requestAPI(id self, SEL _cmd, id endpoint, id params, id completion) {
    @try {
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
            
            // Coin Spam
            if ([ep containsString:@"checkin"] || [ep containsString:@"spin"]) {
                orig_requestAPI(self, _cmd, endpoint, params, completion);
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    @try { orig_requestAPI(self, _cmd, endpoint, params, completion); } @catch (NSException *e) {}
                });
                return;
            }
        }
    } @catch (NSException *e) {
        orig_requestAPI(self, _cmd, endpoint, params, completion);
        return;
    }
    
    orig_requestAPI(self, _cmd, endpoint, params, completion);
}

// ============================================================
// 3. ANTI-BAN (Hide Dylib & Block Debug)
// ============================================================
static const char *(*orig_dyld_get_image_name)(uint32_t);
static const char *new_dyld_get_image_name(uint32_t image_index) {
    const char *name = orig_dyld_get_image_name(image_index);
    if (name && (strstr(name, "ShopeePatcher") || strstr(name, "AntiBan"))) {
        return "/usr/lib/system/libsystem_info.dylib"; // Fake name
    }
    return name;
}

static int (*orig_ptrace)(int, pid_t, caddr_t, int);
static int new_ptrace(int request, pid_t pid, caddr_t addr, int data) {
    return 0; // Block debugger
}

// ============================================================
// 4. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    // 1. Anti-Ban Hooks
    @try {
        MSHookFunction((void *)ptrace, (void *)new_ptrace, (void **)&orig_ptrace);
        MSHookFunction((void *)dyld_get_image_name, (void *)new_dyld_get_image_name, (void **)&orig_dyld_get_image_name);
    } @catch (NSException *e) {}

    // 2. Show Overlay
    showOverlay();
    
    // 3. Hook API (Null-checked to prevent crash)
    @try {
        Class apiManager = NSClassFromString(@"SPAPIManager");
        if (apiManager) {
            MSHookMessageEx(apiManager, @selector(requestAPI:params:completion:), (IMP)&new_requestAPI, (IMP*)&orig_requestAPI);
        }
    } @catch (NSException *e) {}
}
