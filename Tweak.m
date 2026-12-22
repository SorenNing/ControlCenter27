#import "C27Five.h"
#import "C27Localization.h"
#import "C27HookRuntime.h"
#import "C27Symbols27.h"
#import "C27IOS27Experience.h"
#import <QuartzCore/QuartzCore.h>
#import <mach-o/dyld.h>
#import <string.h>

// Glass-free, five-key-free shell. This file only tracks the live C27Shell
// lifecycle (presentation generation + phase flags), which the remaining
// native modules (data switch, cellular rate, power menu, uptime, custom
// Chinese localization) read. There is no custom layout, no glass view,
// no five-key overlay/editor and no module-host cloning.

extern void MSHookMessageEx(Class,SEL,IMP,IMP *);
static __weak id gC27LiveShell;
static BOOL gC27Presenting, gC27Presented;
static NSUInteger gC27PresentationGeneration;
static BOOL gShellPresentInstalled, gShellDismissInstalled;
static int gInstallAttempts;
static BOOL gInstallRetryScheduled;
static BOOL gListHooksInstalled;

FOUNDATION_EXPORT void C27PowerMenuInstall(void);
FOUNDATION_EXPORT void C27CellularRateInstall(void);
FOUNDATION_EXPORT void C27UptimeFixInstall(void);
FOUNDATION_EXPORT void C27UptimeSetPresented(BOOL presented);
FOUNDATION_EXPORT void C27DataSwitchActivate(void);
FOUNDATION_EXPORT void C27ArtworkEffectInstall(void);
FOUNDATION_EXPORT void C27BackdropEffectInstall(void);
FOUNDATION_EXPORT void C27BackdropEffectSyncShell(id shell);

BOOL C27FiveIsPresented(void) { return NSThread.isMainThread && (gC27Presenting || gC27Presented) && gC27LiveShell != nil; }
BOOL C27FiveIsPreparing(void) { return NO; }
id C27FiveLiveShell(void) { return C27FiveIsPresented() ? gC27LiveShell : nil; }
NSUInteger C27FivePresentationGeneration(void) { return C27FiveIsPresented() ? gC27PresentationGeneration : 0; }

// The five-key/editor/module-host installation entry points are intentionally
// inert in this build. Keeping the symbols lets shared native modules link
// without compiling or shipping any of the removed surface.
void C27FiveInstallEditor(void) {}
void C27FiveInstallModuleHooks(void) {}
void C27FiveModulesSetPresented(BOOL presented) { (void)presented; }

static void (*oShellPresent)(id, SEL);
static void (*oShellDismiss)(id, SEL);
static void C27InstallViewHooks(void);

static void C27InvalidateShell(id shell, NSUInteger generation) {
    if (shell != gC27LiveShell || generation != gC27PresentationGeneration) return;
    gC27PresentationGeneration++;
    gC27Presenting = NO;
    gC27Presented = NO;
    gC27LiveShell = nil;
    C27UptimeSetPresented(NO);
}

static void C27ShellPresentHook(id self, SEL cmd) {
    if (gC27LiveShell != self || (!gC27Presenting && !gC27Presented)) {
        gC27PresentationGeneration++;
    }
    gC27LiveShell = self;
    gC27Presenting = YES;
    gC27Presented = NO;
    NSUInteger generation = gC27PresentationGeneration;
    BOOL completed = NO;
    @try {
        C27InstallViewHooks();
        if (oShellPresent) oShellPresent(self, cmd);
        if (self != gC27LiveShell || generation != gC27PresentationGeneration) return;
        completed = YES;
        gC27Presented = YES;
        C27DataSwitchActivate();
        C27ArtworkEffectInstall();
        C27BackdropEffectInstall();
        C27BackdropEffectSyncShell(self);
        C27PowerMenuInstall();
        C27CellularRateInstall();
        C27UptimeSetPresented(YES);
    } @finally {
        if (self == gC27LiveShell && generation == gC27PresentationGeneration) {
            gC27Presenting = NO;
            if (!completed) C27InvalidateShell(self, generation);
        }
    }
}

static void C27ShellDismissHook(id self, SEL cmd) {
    if (self == gC27LiveShell) C27InvalidateShell(self, gC27PresentationGeneration);
    if (oShellDismiss) oShellDismiss(self, cmd);
}

static void C27InstallViewHooks(void) {
    C27IOS27ExperienceInstall();
    C27ArtworkEffectInstall();
    C27BackdropEffectInstall();
    C27PowerMenuInstall();
    Class shellClass = objc_getClass("C27Shell");
    if (!shellClass) {
        if (!gInstallRetryScheduled && gInstallAttempts++ < 120) {
            gInstallRetryScheduled = YES;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 250 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
                gInstallRetryScheduled = NO;
                C27InstallViewHooks();
            });
        }
        return;
    }
    if (!gShellPresentInstalled && C27HookCanInstall(shellClass, @selector(overlayDidPresent), "v", @[])) {
        gShellPresentInstalled = YES;
        MSHookMessageEx(shellClass, @selector(overlayDidPresent), (IMP)C27ShellPresentHook, (IMP *)&oShellPresent);
    }
    if (!gShellDismissInstalled && C27HookCanInstall(shellClass, @selector(overlayDidDismiss), "v", @[])) {
        gShellDismissInstalled = YES;
        MSHookMessageEx(shellClass, @selector(overlayDidDismiss), (IMP)C27ShellDismissHook, (IMP *)&oShellDismiss);
    }
    if (!gListHooksInstalled) {
        gListHooksInstalled = YES;
        C27UptimeFixInstall();
    }
}

__attribute__((constructor)) static void C27FiveInit(void) {
    C27Symbols27Install();
    dispatch_async(dispatch_get_main_queue(), ^{ C27InstallViewHooks(); });
}
