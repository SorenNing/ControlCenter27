#import "C27Five.h"
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <stdlib.h>
#import <dlfcn.h>

// Glass-free + five-key-free build.
//
// The five-key toolbar, the custom layout editor and the dynamic module
// host were removed from this project. What remains here is the tiny set
// of helper symbols the retained native modules (data switch, cellular
// rate, power menu, uptime, localization, glyph lookup, native layout
// restore) still call. Nothing in this file creates layout, glass or
// five-key UI.

// Title for system/third-party modules, used only by localization and the
// carrier/data-switch native panels. No catalog scan, no control-center
// overlay and no persisted slot configuration is touched here.
NSString *C27FiveDisplayTitle(NSString *identifier, NSString *fallback, NSString *moduleName) {
    (void)moduleName;
    if ([fallback isKindOfClass:NSString.class] && fallback.length) return fallback;
    if ([identifier isKindOfClass:NSString.class] && identifier.length) return identifier;
    return @"未命名模块";
}

id C27FiveGet(id object, NSString *key) {
    @try { return object ? [object valueForKey:key] : nil; } @catch (__unused NSException *e) { return nil; }
}

id C27FiveObject(id object, SEL selector) {
    if (!object || !selector || ![object respondsToSelector:selector]) return nil;
    Method m = class_getInstanceMethod(object_getClass(object), selector);
    if (!m) return nil;
    char *ret = method_copyReturnType(m);
    BOOL ok = ret && (!strcmp(ret, "@") || !strcmp(ret, "#"));
    free(ret);
    if (!ok) return nil;
    return ((id(*)(id, SEL))objc_msgSend)(object, selector);
}

BOOL C27FiveBool(id object, SEL selector) {
    if (!object || !selector || ![object respondsToSelector:selector]) return NO;
    Method m = class_getInstanceMethod(object_getClass(object), selector);
    if (!m) return NO;
    char *ret = method_copyReturnType(m);
    BOOL ok = ret && (ret[0] == 'B' || ret[0] == 'c');
    free(ret);
    if (!ok) return NO;
    return ((BOOL(*)(id, SEL))objc_msgSend)(object, selector);
}

void C27FiveVoid(id object, SEL selector) {
    if (!object || !selector || ![object respondsToSelector:selector]) return;
    ((void(*)(id, SEL))objc_msgSend)(object, selector);
}

void C27FiveSetInteger(id object, SEL selector, NSInteger value) {
    if (!object || !selector || ![object respondsToSelector:selector]) return;
    ((void(*)(id, SEL, NSInteger))objc_msgSend)(object, selector, value);
}

// Native material used by the retained data-switch and cellular-rate
// native panels. Calls the prebuilt C27Material factory when available;
// otherwise falls back to a plain clear container so the panel still has
// a valid view hierarchy without any custom glass overlay.
UIView *C27FiveNativeMaterial(NSString *recipe) {
    typedef UIView *(*Factory)(NSString *, CGFloat);
    Factory factory = (Factory)dlsym(RTLD_DEFAULT, "C27Material");
    if (!factory) {
        Class cls = objc_getClass("C27ConnectivityView");
        const char *path = cls ? class_getImageName(cls) : NULL;
        void *image = path ? dlopen(path, RTLD_LAZY | RTLD_NOLOAD) : NULL;
        if (image) {
            factory = (Factory)dlsym(image, "C27Material");
            dlclose(image);
        }
    }
    UIView *view = nil;
    if (factory) {
        @try { view = factory(recipe ?: @"modulesSheer", 1.0); } @catch (__unused NSException *e) {}
    }
    if (![view isKindOfClass:UIView.class]) view = [[UIView alloc] initWithFrame:CGRectZero];
    view.userInteractionEnabled = NO;
    return view;
}

// C27FiveModuleHost is retained as an opaque view class name only so old
// associated-object references in shared code keep compiling and safely
// no-op at runtime. It is never instantiated in this build.
@implementation C27FiveModuleHost
- (instancetype)initWithSlotID:(NSString *)slotID owner:(UIView *)owner {
    (void)slotID; (void)owner;
    return nil;
}
- (NSString *)slotID { return @""; }
- (NSString *)failure { return @""; }
- (UIView *)nativeHost { return nil; }
- (UIView *)owner { return nil; }
- (void)refresh {}
- (void)openNativePanel {}
- (void)close {}
- (id)c27ModuleInstance { return nil; }
@end
