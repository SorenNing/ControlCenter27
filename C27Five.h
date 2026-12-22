#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dispatch/dispatch.h>

// Glass-free + five-key-free build: this header now only carries the small
// runtime helper surface shared by the retained native modules. The five-key
// toolbar, its layout editor and its slot catalog are gone.

// Shell lifecycle flags exposed by Tweak.m (read by retained native modules).
FOUNDATION_EXPORT BOOL C27FiveIsPresented(void);
FOUNDATION_EXPORT BOOL C27FiveIsPreparing(void);
FOUNDATION_EXPORT id C27FiveLiveShell(void);
FOUNDATION_EXPORT NSUInteger C27FivePresentationGeneration(void);

// No-op installers kept for source compatibility with retained callers.
FOUNDATION_EXPORT void C27FiveInstallEditor(void);
FOUNDATION_EXPORT void C27FiveInstallModuleHooks(void);
FOUNDATION_EXPORT void C27FiveModulesSetPresented(BOOL presented);

// Object inspection helpers.
FOUNDATION_EXPORT id C27FiveGet(id object, NSString *key);
FOUNDATION_EXPORT id C27FiveObject(id object, SEL selector);
FOUNDATION_EXPORT BOOL C27FiveBool(id object, SEL selector);
FOUNDATION_EXPORT void C27FiveVoid(id object, SEL selector);
FOUNDATION_EXPORT void C27FiveSetInteger(id object, SEL selector, NSInteger value);

// Retained native panel helpers.
FOUNDATION_EXPORT void C27DataSwitchActivate(void);
FOUNDATION_EXPORT UIView *C27FiveNativeMaterial(NSString *recipe);
FOUNDATION_EXPORT void C27FiveResolveCarrierNames(id client, void (^completion)(NSDictionary<NSNumber *,NSString *> *names));

// Opacity/type compatibility stub only (never instantiated in this build).
@interface C27FiveModuleHost : UIView
@property(nonatomic,copy,readonly) NSString *slotID;
@property(nonatomic,copy,readonly) NSString *failure;
@property(nonatomic,strong,readonly) UIView *nativeHost;
@property(nonatomic,weak) UIView *owner;
- (instancetype)initWithSlotID:(NSString *)slotID owner:(UIView *)owner;
- (void)refresh;
- (void)openNativePanel;
- (void)close;
- (id)c27ModuleInstance;
@end

FOUNDATION_EXPORT void C27DataSwitchOpenForHost(C27FiveModuleHost *host);
FOUNDATION_EXPORT void C27DataSwitchInstallGestures(C27FiveModuleHost *host);
FOUNDATION_EXPORT void C27DataSwitchRegisterHost(id module, C27FiveModuleHost *host);
