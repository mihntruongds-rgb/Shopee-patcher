#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <substrate.h>
#import <sys/sysctl.h>
#import <mach-o/dyld.h>
#import <sys/stat.h>
#import <unistd.h>

// ============================================================
// 1. GLOW TEXT OVERLAY (SF Pro Rounded)
// ============================================================
static UIWindow *overlayWindow = nil;
static UILabel *glowLabel = nil;
static CABasicAnimation *glowAnimation = nil;

static void startGlowAnimation() {
    if (!glowLabel) return;
    
    // Pulsing shadow (Glow) animation
    glowAnimation = [CABasicAnimation animationWithKeyPath:@"shadowRadius"];
    glowAnimation.fromValue = @(2.0);
    glowAnimation.toValue = @(15.0);
    glowAnimation.duration = 1.5;
    glowAnimation.autoreverses = YES;
    glowAnimation.repeatCount = HUGE_VALF;
    glowAnimation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    
    [glowLabel.layer addAnimation:glowAnimation forKey:@"glowPulse"];
}

static void createOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (overlayWindow) return;
        
        // Create floating window
        overlayWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 80, [UIScreen mainScreen].bounds.size.width, 60)];
        overlayWindow.windowLevel = UIWindowLevelAlert + 1;
        overlayWindow.backgroundColor = [UIColor clearColor];
        overlayWindow.userInteractionEnabled = NO;
        
        // SF Pro Rounded Font
        UIFont *roundedFont = [UIFont fontWithName:@"SFProRounded-Bold" size:26];
        if (!roundedFont) {
            roundedFont = [UIFont systemFontOfSize:26 weight:UIFontWeightBold];
        }
        
        glowLabel = [[UILabel alloc] initWithFrame:overlayWindow.bounds];
        glowLabel.text = @"mihntruong ios";
        glowLabel.textColor = [UIColor whiteColor];
        glowLabel.font = roundedFont;
        glowLabel.textAlignment = NSTextAlignmentCenter;
        glowLabel.layer.shadowColor = [UIColor whiteColor].CGColor;
        glowLabel.layer.shadowOffset = CGSizeZero;
        glowLabel.layer.shadowOpacity = 1.0;
        glowLabel.layer.shadowRadius = 10.0;
        
        // Anti-screenshot secure layer trick
        UITextField *secureField = [[UITextField alloc] init];
        secureField.secureTextEntry = YES;
        [overlayWindow addSubview:secureField];
        [secureField becomeFirstResponder];
        
        [overlayWindow addSubview:glowLabel];
        overlayWindow.hidden = NO;
        
        startGlowAnimation();
    });
}

// ============================================================
// 2. ANTI-FRIDA & ANTI-DEBUG (Hide tweak)
// ============================================================
static int (*orig_ptrace)(int, pid_t, caddr_t, int);
static int new_ptrace(int request, pid_t pid, caddr_t addr, int data) {
    return 0; // Block debugger attachment
}

static int (*orig_sysctl)(int *, u_int, void *, size_t *, void *, size_t);
static int new_sysctl(int *name, u_int namelen, void *info, size_t *infosize, void *newinfo, size_t newinfosize) {
    int ret = orig_sysctl(name, namelen, info, infosize, newinfo, newinfosize);
    if (ret == 0 && info) {
        if (namelen >= 2 && name[0] == CTL_KERN && name[1] == KERN_PROC) {
            struct kinfo_proc *proc = (struct kinfo_proc *)info;
            proc->kp_proc.p_flag &= ~P_TRACED; // Hide debugger flag
        } else if (namelen >= 2 && name[0] == CTL_HW && name[1] == HW_MACHINE) {
            strcpy((char *)info, "iPhone14,2");
            if (infosize) *infosize = strlen("iPhone14,2") + 1;
        }
    }
    return ret;
}

static int (*orig_stat)(const char *, struct stat *);
static int new_stat(const char *path, struct stat *buf) {
    if (strstr(path, "Frida") || strstr(path, "frida") || strstr(path, "cycript") || strstr(path, "Cydia")) return -1;
    return orig_stat(path, buf);
}

// ============================================================
// 3. VPN/PROXY DETECTION BYPASS
// ============================================================
static NSDictionary *(*orig_getifaddrs)(void);
static NSDictionary *new_getifaddrs(void) {
    // Return nil interfaces to trick the app into thinking there is no VPN
    return @{};
}

// ============================================================
// 4. CLEAN CHECKOUT & FINGERPRINT
// ============================================================
static void clearFingerprintCache() {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:@"sp_device_fingerprint"];
    [defaults removeObjectForKey:@"sp_device_id"];
    [defaults removeObjectForKey:@"sp_risk_token"];
    [defaults removeObjectForKey:@"is_jailbroken"];
    [defaults removeObjectForKey:@"is_vpn"];
    [defaults synchronize];
}

// ============================================================
// 5. INITIALIZATION
// ============================================================
__attribute__((constructor))
static void init() {
    // Anti-Debug
    MSHookFunction((void *)ptrace, (void *)new_ptrace, (void **)&orig_ptrace);
    MSHookFunction((void *)sysctl, (void *)new_sysctl, (void **)&orig_sysctl);
    MSHookFunction((void *)stat, (void *)new_stat, (void **)&orig_stat);
    
    // Network Spoof
    MSHookFunction((void *)getifaddrs, (void *)new_getifaddrs, (void **)&orig_getifaddrs);
    
    // Clear Cache
    clearFingerprintCache();
    
    // Overlay
    createOverlay();
}
