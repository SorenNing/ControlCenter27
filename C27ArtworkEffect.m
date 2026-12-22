#import "C27Five.h"
#import "C27HookRuntime.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

// "Now Playing" no-artwork placeholder tint (the ONLY effect kept in this
// glass-free / five-key-free build).
// Changes the artwork view's OWN background colour to a soft neutral grey
// while there is no album art; the two pre-native Restore calls from the
// original are removed so it never flashes back to white for a frame.

extern void MSHookMessageEx(Class, SEL, IMP, IMP *);

static BOOL C27ArtIsKind(id view, const char *name) {
    if (!view || !name) return NO;
    Class cls = objc_getClass(name);
    return cls && [view isKindOfClass:cls];
}
static id C27ArtIvar(id object, const char *name) {
    if (!object || !name) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    const char *type = ivar ? ivar_getTypeEncoding(ivar) : NULL;
    return (type && type[0] == '@' && type[1] != '?') ? object_getIvar(object, ivar) : nil;
}

#include "C27ArtworkEffect.inc"

void C27ArtworkEffectInstall(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ C27ArtworkEffectInstall(); });
        return;
    }
    C27ArtInstallHooks();
}
void C27ArtworkEffectRestoreAll(void) {
    if (!NSThread.isMainThread) return;
    C27ArtRestoreAll();
}
