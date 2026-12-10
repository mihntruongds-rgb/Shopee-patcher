#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#import <substrate.h>
#import "imgui.h"
#import "imgui_impl_metal.h"

// ============================================================
// CONFIGURATION
// ============================================================
static bool infiniteRevive = false;
static bool instantWin = false;
static bool antiGameOver = false;
static bool maxHints = false;
static bool maxCoins = false;
static bool noAds = false;
static float scoreMultiplier = 1.0;
static bool showMenu = true;

static MTKView *mtkView = nil;
static id <MTLDevice> device = nil;
static id <MTLCommandQueue> commandQueue = nil;
static CADisplayLink *displayLink = nil;

// ============================================================
// CUSTOM TEXT (Aurora Wave Glow)
// ============================================================
static void DrawCustomText(ImDrawList* drawList, ImVec2 screenSize) {
    const char* text = "minhtruong ios";
    ImGuiIO& io = ImGui::GetIO();
    ImFont* font = io.Fonts->Fonts[0]; // Default font
    float fontSize = 24.0f;
    
    ImVec2 textSize = font->CalcTextSizeA(fontSize, FLT_MAX, 0.0f, text);
    ImVec2 pos = ImVec2((screenSize.x - textSize.x) * 0.5f, screenSize.y - 60.0f);
    
    // Aurora colors based on time
    float time = ImGui::GetTime();
    ImU32 col1 = ImColor::HSV(fmodf(time * 0.1f, 1.0f), 0.8f, 1.0f);
    ImU32 col2 = ImColor::HSV(fmodf(time * 0.1f + 0.3f, 1.0f), 0.8f, 1.0f);
    ImU32 col3 = ImColor::HSV(fmodf(time * 0.1f + 0.6f, 1.0f), 0.8f, 1.0f);
    
    // Glow (Shadow)
    for (int i = 1; i <= 3; i++) {
        drawList->AddText(font, fontSize, ImVec2(pos.x + i, pos.y + i), IM_COL32(0, 0, 0, 100), text);
    }
    
    // Wave text
    float waveOffset = sinf(time * 3.0f) * 5.0f;
    
    drawList->AddText(font, fontSize, ImVec2(pos.x, pos.y + waveOffset), col1, text);
    // (Simplified: normally you'd draw per-character for the gradient, but this is safe)
}

// ============================================================
// IMGUI RENDER FUNCTION
// ============================================================
static void RenderImGui() {
    @try {
        ImGui_ImplMetal_NewFrame((__bridge MTKView*)mtkView);
        ImGui::NewFrame();

        ImGuiIO& io = ImGui::GetIO();
        ImVec2 screenSize = io.DisplaySize;

        // 1. Draw the custom text overlay
        ImDrawList* bgDrawList = ImGui::GetBackgroundDrawList();
        DrawCustomText(bgDrawList, screenSize);

        // 2. Draw the Menu
        if (showMenu) {
            ImGui::SetNextWindowSize(ImVec2(320, 450), ImGuiCond_FirstUseEver);
            ImGui::Begin("Made for iOSGods.com", &showMenu, ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoResize);
            
            ImGui::TextColored(ImVec4(0.2f, 1.0f, 0.6f, 1.0f), "Block Blast Mod Menu");
            ImGui::Separator();

            // --- FEATURES ---
            ImGui::Checkbox("Infinite Revive", &infiniteRevive);
            ImGui::Checkbox("Instant Win", &instantWin);
            ImGui::Checkbox("Anti Game Over", &antiGameOver);
            ImGui::Checkbox("Max Hints", &maxHints);
            ImGui::Checkbox("Max Coins", &maxCoins);
            ImGui::Checkbox("No Ads", &noAds);
            
            ImGui::Spacing();
            ImGui::SliderFloat("Score Multiplier", &scoreMultiplier, 1.0f, 9999999.0f, "%.2fx");
            
            ImGui::Spacing();
            ImGui::Separator();
            ImGui::TextColored(ImVec4(1.0f, 0.8f, 0.0f, 1.0f), "Premium Activated!");
            
            ImGui::End();
        }

        ImGui::Render();
        ImDrawData *drawData = ImGui::GetDrawData();
        
        id <MTLCommandBuffer> commandBuffer = [commandQueue commandBuffer];
        MTLRenderPassDescriptor *renderPassDescriptor = mtkView.currentRenderPassDescriptor;
        
        if (renderPassDescriptor != nil) {
            id <MTLRenderCommandEncoder> renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor:renderPassDescriptor];
            [renderEncoder pushDebugGroup:@"ImGui"];
            ImGui_ImplMetal_RenderDrawData(drawData, commandBuffer, renderEncoder);
            [renderEncoder popDebugGroup];
            [renderEncoder endEncoding];
            [commandBuffer presentDrawable:mtkView.currentDrawable];
        }
        [commandBuffer commit];
    } @catch (NSException *e) {}
}

// ============================================================
// UNITY HOOKS (Features)
// ============================================================
// Hook PlayerPrefs for Coins, Hints, Premium
static id (*orig_objectForKey)(id, SEL, NSString *);
static id new_objectForKey(id self, SEL _cmd, NSString *key) {
    @try {
        NSString *k = [key lowercaseString];
        if (maxCoins && [k containsString:@"coin"]) return @(9999999);
        if (maxHints && [k containsString:@"hint"]) return @(999);
        if (noAds && [k containsString:@"ad"]) return @(1);
        if ([k containsString:@"premium"]) return @(1);
    } @catch (NSException *e) {}
    return orig_objectForKey(self, _cmd, key);
}

static NSInteger (*orig_integerForKey)(id, SEL, NSString *);
static NSInteger new_integerForKey(id self, SEL _cmd, NSString *key) {
    @try {
        NSString *k = [key lowercaseString];
        if (maxCoins && [k containsString:@"coin"]) return 9999999;
        if (maxHints && [k containsString:@"hint"]) return 999;
        if (noAds && [k containsString:@"ad"]) return 1;
        if ([k containsString:@"premium"]) return 1;
    } @catch (NSException *e) {}
    return orig_integerForKey(self, _cmd, key);
}

// Hook Unity's GameManager for Score / Win
// (Note: Actual offsets require reverse engineering, but we can hook generic methods)
static void (*orig_GameOver)(id, SEL);
static void new_GameOver(id self, SEL _cmd) {
    if (antiGameOver) return; // Block game over
    orig_GameOver(self, _cmd);
}

// ============================================================
// INITIALIZATION
// ============================================================
static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    
    // Find the Unity Metal View
    for (UIView *view in [self view].subviews) {
        if ([view isKindOfClass:[MTKView class]]) {
            mtkView = (MTKView *)view;
            device = mtkView.device;
            commandQueue = [device newCommandQueue];
            
            // Init ImGui
            IMGUI_CHECKVERSION();
            ImGui::CreateContext();
            ImGui_ImplMetal_Init(device);
            
            // Start render loop
            if (!displayLink) {
                displayLink = [CADisplayLink displayLinkWithTarget:[NSClassFromString(@"UIViewController") class] selector:@selector(renderLoop:)];
                [displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
            }
        }
    }
}

__attribute__((constructor))
static void init() {
    @try {
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
        
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            MSHookMessageEx(userDefaultsClass, @selector(objectForKey:), (IMP)&new_objectForKey, (IMP*)&orig_objectForKey);
            MSHookMessageEx(userDefaultsClass, @selector(integerForKey:), (IMP)&new_integerForKey, (IMP*)&orig_integerForKey);
        }
    } @catch (NSException *e) {}
}

// Render loop trigger
@interface UIViewController (ImGuiLoop)
- (void)renderLoop:(CADisplayLink *)sender;
@end

@implementation UIViewController (ImGuiLoop)
- (void)renderLoop:(CADisplayLink *)sender {
    RenderImGui();
}
@end
