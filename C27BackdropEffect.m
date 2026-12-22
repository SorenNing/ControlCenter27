#import "C27Five.h"
#import "C27HookRuntime.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

// Light-mode full-screen Control Center backdrop density.
//
// Uses the STOCK system recipe @"modulesBackground" (untouched). In light
// mode the frosted background looks too transparent over bright wallpapers,
// so we simply raise the native MTMaterialView `weighting` (0..1, default
// 1.0) on the shell's background view. Dark mode leaves weighting stock.

extern void MSHookMessageEx(Class, SEL, IMP, IMP *);

static Class gLBMaterialClass;
static char kLBApplied, kLBSavedWeight;
// Stock weighting for C27Shell._background is 1.0. Light mode raises it so
// the frosted material is denser; dark mode restores the saved stock value.
static const double kLBWeighting = 1.35;

static BOOL C27LBIsMaterial(id view) {
    if (!gLBMaterialClass) gLBMaterialClass = objc_getClass("MTMaterialView");
    return gLBMaterialClass && [view isKindOfClass:gLBMaterialClass];
}
static id C27LBIvar(id shell, const char *name) {
    if (!shell || !name) return nil;
    Ivar iv = class_getInstanceVariable(object_getClass(shell), name);
    const char *t = iv ? ivar_getTypeEncoding(iv) : NULL;
    return (t && t[0] == '@' && t[1] != '?') ? object_getIvar(shell, iv) : nil;
}
static BOOL C27LBIsDark(UIView *v) {
    UIUserInterfaceStyle s = v ? v.traitCollection.userInterfaceStyle : UIUserInterfaceStyleUnspecified;
    if (s == UIUserInterfaceStyleUnspecified) s = UITraitCollection.currentTraitCollection.userInterfaceStyle;
    if (s == UIUserInterfaceStyleUnspecified) s = UIScreen.mainScreen.traitCollection.userInterfaceStyle;
    return s == UIUserInterfaceStyleDark;
}

static void C27LBApplyToShell(id shell) {
    if (!NSThread.isMainThread || !shell) return;
    id bg = C27LBIvar(shell, "_background");
    if (![bg isKindOfClass:UIView.class] || !C27LBIsMaterial(bg)) return;
    SEL setW = sel_registerName("setWeighting:");
    SEL getW = sel_registerName("weighting");
    Class cls = object_getClass(bg);
    if (!C27HookCanInstall(cls, setW, "v", @[@"d"])) return;
    BOOL applied = [objc_getAssociatedObject(bg, &kLBApplied) boolValue];
    if (C27LBIsDark((UIView *)bg)) {
        if (applied) {
            NSNumber *saved = objc_getAssociatedObject(bg, &kLBSavedWeight);
            if (saved) { ((void(*)(id, SEL, double))objc_msgSend)(bg, setW, saved.doubleValue); }
            objc_setAssociatedObject(bg, &kLBApplied, nil, OBJC_ASSOCIATION_ASSIGN);
            objc_setAssociatedObject(bg, &kLBSavedWeight, nil, OBJC_ASSOCIATION_ASSIGN);
        }
        return;
    }
    if (!applied) {
        double cur = 1.0;
        if (C27HookCanInstall(cls, getW, "d", @[]))
            cur = ((double(*)(id, SEL))objc_msgSend)(bg, getW);
        objc_setAssociatedObject(bg, &kLBSavedWeight, @(cur), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(bg, &kLBApplied, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    ((void(*)(id, SEL, double))objc_msgSend)(bg, setW, kLBWeighting);
}

void C27BackdropEffectInstall(void) { /* applied on shell layout/present */ }
void C27BackdropEffectSyncShell(id shell) { C27LBApplyToShell(shell); }
