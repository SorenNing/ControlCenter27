// Only the native no-artwork placeholder is retinted. Never change the
// artwork/image view alpha, filters, shadow or the media card's outer plate.
static char c27ArtworkStateKey;
static char c27ArtworkNativeDepthKey;
static NSUInteger C27ArtNativeDepth(id media) {
    return [objc_getAssociatedObject(media,&c27ArtworkNativeDepthKey) unsignedIntegerValue];
}
static void C27ArtBeginNative(id media) {
    objc_setAssociatedObject(media,&c27ArtworkNativeDepthKey,
        @(C27ArtNativeDepth(media)+1),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static BOOL C27ArtEndNative(id media) {
    NSUInteger depth=C27ArtNativeDepth(media);
    if (depth<=1) {
        objc_setAssociatedObject(media,&c27ArtworkNativeDepthKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return YES;
    }
    objc_setAssociatedObject(media,&c27ArtworkNativeDepthKey,@(depth-1),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return NO;
}
@interface C27ArtworkPlaceholderState : NSObject
@property(nonatomic,weak) id media;
@property(nonatomic,weak) UIView *surface;
@property(nonatomic,strong) UIColor *originalColor;
@property(nonatomic,strong) UIColor *appliedColor;
@property(nonatomic,strong) id originalCompositing;
@property(nonatomic) BOOL removedCompositing;
@property(nonatomic) BOOL applied;
- (void)captureNativeChanges;
- (void)restore;
@end
@implementation C27ArtworkPlaceholderState
- (void)captureNativeChanges {
    if (!_applied || !_surface) return;
    if (![_surface.backgroundColor isEqual:_appliedColor])
        _originalColor=_surface.backgroundColor;
    id nativeCompositing=_surface.layer.compositingFilter;
    if (_removedCompositing && !nativeCompositing) return;
    _originalCompositing=nativeCompositing;
    _removedCompositing=[nativeCompositing isEqual:@"plusL"];
}
- (void)restore {
    if (!_applied) return;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    if ([_surface.backgroundColor isEqual:_appliedColor])
        _surface.backgroundColor=_originalColor;
    if (_removedCompositing && !_surface.layer.compositingFilter)
        _surface.layer.compositingFilter=_originalCompositing;
    [CATransaction commit];
    _applied=NO;
    _originalColor=nil;
    _originalCompositing=nil;
}
- (void)dealloc { [self restore]; }
@end
static NSHashTable<C27ArtworkPlaceholderState *> *c27ArtworkStates;
static void C27ArtRestore(id media) {
    C27ArtworkPlaceholderState *state=objc_getAssociatedObject(media,&c27ArtworkStateKey);
    [state restore];
}
static void C27ArtRestoreAll(void) {
    for (C27ArtworkPlaceholderState *state in c27ArtworkStates.allObjects) [state restore];
}
static void C27ArtUpdate(id media) {
    if (!NSThread.isMainThread || !C27ArtIsKind(media,"C27NowPlayingView") ||
        C27ArtNativeDepth(media)) return;
    UIView *root=C27ArtIvar(C27FiveLiveShell(),"_root");
    id artwork=C27FiveObject(C27ArtIvar(media,"_np"),sel_registerName("artworkView"));
    UIView *target=[artwork isKindOfClass:UIView.class] ? (UIView *)artwork : nil;
    SEL imageSelector=sel_registerName("artworkImage");
    // Do not use _np15Placeholder: that flag controls text, not album art.
    BOOL imageKnown=artwork && C27HookCanInstall(object_getClass(artwork),imageSelector,"@",@[]);
    id image=imageKnown ? C27FiveObject(artwork,imageSelector) : nil;
    BOOL active=root && target && imageKnown && !image && [target isDescendantOfView:root];
    C27ArtworkPlaceholderState *state=objc_getAssociatedObject(media,&c27ArtworkStateKey);
    if (state && (!active || state.surface!=target)) [state restore];
    if (!active) return;
    if (!state) {
        state=[C27ArtworkPlaceholderState new];
        objc_setAssociatedObject(media,&c27ArtworkStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!c27ArtworkStates) c27ArtworkStates=[NSHashTable weakObjectsHashTable];
        [c27ArtworkStates addObject:state];
    }
    if (state.applied) [state captureNativeChanges];
    else {
        state.surface=target;
        state.originalColor=target.backgroundColor;
        state.originalCompositing=target.layer.compositingFilter;
        state.removedCompositing=[state.originalCompositing isEqual:@"plusL"];
        state.appliedColor=[UIColor colorWithWhite:0.50 alpha:0.35];
        state.applied=YES;
    }
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    if (state.removedCompositing) target.layer.compositingFilter=nil;
    target.backgroundColor=state.appliedColor;
    [CATransaction commit];
}
static IMP c27ArtworkTuneOriginal, c27ArtworkChangeOriginal;
static void C27ArtTune(id media,SEL cmd) {
    // Suppress nested _artworkChanged callbacks while native tuning runs;
    // the grey colour is re-applied right after (no white restore flash).
    C27ArtBeginNative(media);
    @try {
        if (c27ArtworkTuneOriginal) ((void(*)(id,SEL))c27ArtworkTuneOriginal)(media,cmd);
    } @finally {
        if (C27ArtEndNative(media)) C27ArtUpdate(media);
    }
}
static void C27ArtChanged(id media,SEL cmd) {
    C27ArtBeginNative(media);
    @try {
        if (c27ArtworkChangeOriginal) ((void(*)(id,SEL))c27ArtworkChangeOriginal)(media,cmd);
    } @finally {
        if (C27ArtEndNative(media)) C27ArtUpdate(media);
    }
}
static void C27ArtInstallHooks(void) {
    Class cls=objc_getClass("C27NowPlayingView");
    static BOOL installed[2];
    const struct {const char *name; IMP hook; IMP *original;} hooks[]={
        {"_tuneArtwork",(IMP)C27ArtTune,&c27ArtworkTuneOriginal},
        {"_artworkChanged",(IMP)C27ArtChanged,&c27ArtworkChangeOriginal}
    };
    for (NSUInteger i=0;i<2;i++) {
        SEL sel=sel_registerName(hooks[i].name);
        if (installed[i] || !C27HookCanInstall(cls,sel,"v",@[])) continue;
        installed[i]=YES;
        MSHookMessageEx(cls,sel,hooks[i].hook,hooks[i].original);
    }
}
