#import "TrainUnityFrameworkHost.h"
#import <UIKit/UIKit.h>
#import <mach-o/dyld.h>

#if __has_include(<UnityFramework/UnityFramework.h>)
#import <UnityFramework/UnityFramework.h>
#define TT_UNITY_FRAMEWORK_LINKED 1
#else
#define TT_UNITY_FRAMEWORK_LINKED 0
#endif

#if __has_include(<UnityFramework/UnityInterface.h>)
#import <UnityFramework/UnityInterface.h>
#elif TT_UNITY_FRAMEWORK_LINKED
extern "C" void UnitySendMessage(const char *objectName, const char *methodName, const char *message);
#endif

static NSString * const TTUnityBridgeObject = @"TaptionTrainRailWorldBridge";
static NSString * const TTUnityEventNotification = @"TaptionTrainRailWorldEvent";

#if TT_UNITY_FRAMEWORK_LINKED
static const MachHeader *TTMainExecuteHeader(void) {
    return (const MachHeader *)_dyld_get_image_header(0);
}

static void TTRunUnityEmbedded(UnityFramework *framework, NSDictionary *launchOptions) {
    // Unity 6000's BootConfig parser expects argv[0] even for a SwiftUI host.
    // Passing argc=0/argv=NULL crashes before the first Unity scene on device.
    static char processName[] = "TaptionTrain";
    char *arguments[] = { processName, NULL };
    [framework runEmbeddedWithArgc:1 argv:arguments appLaunchOpts:launchOptions ?: @{}];
}
#endif

#if TT_UNITY_FRAMEWORK_LINKED
@interface TrainUnityFrameworkHost () <UnityFrameworkListener>
#else
@interface TrainUnityFrameworkHost ()
#endif
@property (nonatomic, readwrite) TrainUnityFrameworkState state;
@property (nonatomic, strong) NSMutableArray<NSDictionary<NSString *, NSString *> *> *pendingMessages;
@property (nonatomic, assign) BOOL bridgeReady;
@property (nonatomic, assign) BOOL surfaceAttached;
@property (nonatomic, assign) NSUInteger attachAttempt;
@property (nonatomic, weak) UIView *containerView;
@property (nonatomic, weak) UIWindow *nativeWindow;
#if TT_UNITY_FRAMEWORK_LINKED
@property (nonatomic, strong) UnityFramework *unityFramework;
#endif
@end

@implementation TrainUnityFrameworkHost

+ (BOOL)isUnityFrameworkLinked {
#if TT_UNITY_FRAMEWORK_LINKED
    return YES;
#else
    return NO;
#endif
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _state = TrainUnityFrameworkStateUnavailable;
        _pendingMessages = [NSMutableArray array];
        _bridgeReady = NO;
        _surfaceAttached = NO;
        _attachAttempt = 0;
        [[NSNotificationCenter defaultCenter]
            addObserver:self
            selector:@selector(receiveUnityNotification:)
            name:TTUnityEventNotification
            object:nil];
#if TT_UNITY_FRAMEWORK_LINKED
        _state = TrainUnityFrameworkStateStopped;
#endif
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)isFrameworkAvailable {
#if TT_UNITY_FRAMEWORK_LINKED
    return YES;
#else
    return NO;
#endif
}

- (BOOL)startFullScreenWithLaunchOptions:(NSDictionary *)launchOptions {
    if (![NSThread isMainThread]) {
        __block BOOL started = NO;
        dispatch_sync(dispatch_get_main_queue(), ^{
            started = [self startFullScreenWithLaunchOptions:launchOptions];
        });
        return started;
    }

#if TT_UNITY_FRAMEWORK_LINKED
    if (self.state == TrainUnityFrameworkStateRunning) {
        [self showFullScreen];
        return YES;
    }

    self.unityFramework = [UnityFramework getInstance];
    if (self.unityFramework == nil) {
        [self transitionToState:TrainUnityFrameworkStateUnavailable];
        return NO;
    }

    [self.unityFramework setExecuteHeader:TTMainExecuteHeader()];
    [self.unityFramework setDataBundleId:(NSBundle.mainBundle.bundleIdentifier ?: @"").UTF8String];
    [self.unityFramework registerFrameworkListener:self];
    self.bridgeReady = NO;
    TTRunUnityEmbedded(self.unityFramework, launchOptions);
    [self.unityFramework showUnityWindow];
    [self transitionToState:TrainUnityFrameworkStateRunning];
    [self flushPendingMessages];
    return YES;
#else
    [self transitionToState:TrainUnityFrameworkStateUnavailable];
    return NO;
#endif
}

- (BOOL)startEmbeddedInView:(UIView *)containerView launchOptions:(NSDictionary *)launchOptions {
    if (![NSThread isMainThread]) {
        __block BOOL started = NO;
        dispatch_sync(dispatch_get_main_queue(), ^{
            started = [self startEmbeddedInView:containerView launchOptions:launchOptions];
        });
        return started;
    }

    if (containerView == nil) {
        return NO;
    }

#if TT_UNITY_FRAMEWORK_LINKED
    self.containerView = containerView;
    self.attachAttempt = 0;
    self.nativeWindow = containerView.window ?: self.nativeWindow;

    if (self.state != TrainUnityFrameworkStateRunning) {
        self.unityFramework = [UnityFramework getInstance];
        if (self.unityFramework == nil) {
            [self transitionToState:TrainUnityFrameworkStateUnavailable];
            return NO;
        }

        [self.unityFramework setExecuteHeader:TTMainExecuteHeader()];
        [self.unityFramework setDataBundleId:(NSBundle.mainBundle.bundleIdentifier ?: @"").UTF8String];
        [self.unityFramework registerFrameworkListener:self];
        self.bridgeReady = NO;
        TTRunUnityEmbedded(self.unityFramework, launchOptions);
        [self transitionToState:TrainUnityFrameworkStateRunning];
    }

    [self attachToView:containerView];
    [self.unityFramework pause:false];
    [self flushPendingMessages];
    return YES;
#else
    [self transitionToState:TrainUnityFrameworkStateUnavailable];
    return NO;
#endif
}

- (void)attachToView:(UIView *)containerView {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self attachToView:containerView];
        });
        return;
    }
#if TT_UNITY_FRAMEWORK_LINKED
    if (self.state != TrainUnityFrameworkStateRunning || containerView == nil) {
        return;
    }

    self.containerView = containerView;
    self.nativeWindow = containerView.window ?: self.nativeWindow;
    UIView *unityView = (UIView *)self.unityFramework.appController.unityView;
    if (unityView == nil) {
        // Unity creates the Metal view asynchronously after runEmbedded. A
        // single attach attempt is racy on device, so keep retrying briefly
        // while retaining the exact container supplied by SwiftUI.
        self.surfaceAttached = NO;
        if (self.attachAttempt < 120 && self.containerView == containerView) {
            self.attachAttempt += 1;
            __weak TrainUnityFrameworkHost *weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                TrainUnityFrameworkHost *strongSelf = weakSelf;
                if (strongSelf != nil && strongSelf.containerView == containerView) {
                    [strongSelf attachToView:containerView];
                }
            });
        }
        return;
    }
    BOOL didReparent = unityView.superview != containerView;
    BOOL frameChanged = !CGRectEqualToRect(unityView.frame, containerView.bounds);
    if (didReparent) {
        [unityView removeFromSuperview];
        [containerView insertSubview:unityView atIndex:0];
    }
    if (frameChanged) {
        unityView.frame = containerView.bounds;
    }
    if (unityView.autoresizingMask != (UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight)) {
        unityView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    unityView.hidden = NO;
    unityView.alpha = 1.0;
    unityView.userInteractionEnabled = YES;
    self.surfaceAttached = YES;
    if (!containerView.clipsToBounds) {
        containerView.clipsToBounds = YES;
    }

    // runEmbedded makes Unity's private window key. The rail world is hosted
    // inside the SwiftUI surface, so immediately restore the app window and
    // keep the Unity window hidden while its Metal view continues rendering.
    UIWindow *unityWindow = self.unityFramework.appController.window;
    if (unityWindow != self.nativeWindow && !unityWindow.hidden) {
        unityWindow.hidden = YES;
    }
    if (self.nativeWindow != nil && !self.nativeWindow.isKeyWindow) {
        [self.nativeWindow makeKeyAndVisible];
    }
#if DEBUG
    if (didReparent) {
    NSLog(@"[UNITYBASE1] Unity Metal surface attached: %@", NSStringFromCGRect(containerView.bounds));
    }
#endif
#else
    (void)containerView;
#endif
}

- (void)leaveEmbeddedView {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self leaveEmbeddedView];
        });
        return;
    }
#if TT_UNITY_FRAMEWORK_LINKED
    self.surfaceAttached = NO;
    self.attachAttempt = 0;
    [self.unityFramework pause:true];
    UIView *unityView = (UIView *)self.unityFramework.appController.unityView;
    [unityView removeFromSuperview];
    self.containerView = nil;
    [self.nativeWindow makeKeyAndVisible];
#endif
}

- (void)setPaused:(BOOL)paused {
#if TT_UNITY_FRAMEWORK_LINKED
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self setPaused:paused];
        });
        return;
    }
    if (self.state == TrainUnityFrameworkStateRunning) {
        [self.unityFramework pause:paused];
    }
#else
    (void)paused;
#endif
}

- (void)showFullScreen {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self showFullScreen];
        });
        return;
    }
#if TT_UNITY_FRAMEWORK_LINKED
    if (self.state == TrainUnityFrameworkStateRunning) {
        UIView *unityView = (UIView *)self.unityFramework.appController.unityView;
        UIViewController *rootController = self.unityFramework.appController.rootViewController;
        if (rootController.view != unityView) {
            rootController.view = unityView;
        }
        self.containerView = nil;
        self.unityFramework.appController.window.hidden = NO;
        [self.unityFramework showUnityWindow];
        [self.unityFramework pause:false];
    }
#endif
}

- (void)unload {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self unload];
        });
        return;
    }
#if TT_UNITY_FRAMEWORK_LINKED
    if (self.unityFramework != nil && self.state == TrainUnityFrameworkStateRunning) {
        [self.unityFramework unloadApplication];
        [self transitionToState:TrainUnityFrameworkStateUnloaded];
    }
#else
    [self transitionToState:TrainUnityFrameworkStateUnavailable];
#endif
}

- (void)sendDatasetJSON:(NSString *)json {
    [self sendMethod:@"ReceiveDatasetJson" payload:json];
}

- (void)sendRealtimeJSON:(NSString *)json {
    [self sendMethod:@"ReceiveRealtimeJson" payload:json];
}

- (void)sendTrainProgressJSON:(NSString *)json {
    [self sendMethod:@"ReceiveTrainProgressJson" payload:json];
}

- (void)selectStationID:(NSString *)stationID {
    [self sendMethod:@"SelectStation" payload:stationID];
}

- (void)setDetailLevel:(NSString *)level {
    [self sendMethod:@"SetDetailLevel" payload:level];
}

- (void)sendViewportJSON:(NSString *)json {
    [self sendMethod:@"ReceiveViewportJson" payload:json];
}

- (void)sendFocusJSON:(NSString *)json {
    [self sendMethod:@"ReceiveFocusJson" payload:json];
}

- (void)sendMapCommand:(NSString *)command {
    [self sendMethod:@"ReceiveMapCommand" payload:command];
}

- (void)captureDiagnosticScreenshotNamed:(NSString *)fileName {
    [self sendMethod:@"CaptureDiagnosticScreenshot" payload:fileName];
}

- (void)sendMethod:(NSString *)method payload:(NSString *)payload {
    if (method.length == 0 || payload.length == 0) {
        return;
    }
#if TT_UNITY_FRAMEWORK_LINKED
    if (self.state != TrainUnityFrameworkStateRunning || !self.bridgeReady) {
        // Unity can report "running" before the scene's bridge object has
        // been created.  Keep only the newest message of each kind so a slow
        // first scene never receives stale timetable/realtime snapshots.
        NSIndexSet *duplicates = [self.pendingMessages indexesOfObjectsPassingTest:
            ^BOOL(NSDictionary<NSString *, NSString *> *message, NSUInteger index, BOOL *stop) {
                (void)index;
                (void)stop;
                return [message[@"method"] isEqualToString:method];
            }];
        if (duplicates.count > 0) {
            [self.pendingMessages removeObjectsAtIndexes:duplicates];
        }
        [self.pendingMessages addObject:@{ @"method": method, @"payload": payload }];
        return;
    }
    UnitySendMessage(TTUnityBridgeObject.UTF8String, method.UTF8String, payload.UTF8String);
#else
    (void)method;
    (void)payload;
#endif
}

- (void)flushPendingMessages {
#if TT_UNITY_FRAMEWORK_LINKED
    if (self.state != TrainUnityFrameworkStateRunning || !self.bridgeReady) {
        return;
    }
    NSArray<NSDictionary<NSString *, NSString *> *> *messages = [self.pendingMessages copy];
    [self.pendingMessages removeAllObjects];
    for (NSDictionary<NSString *, NSString *> *message in messages) {
        UnitySendMessage(
            TTUnityBridgeObject.UTF8String,
            message[@"method"].UTF8String,
            message[@"payload"].UTF8String
        );
    }
#endif
}

- (void)receiveUnityEvent:(NSString *)eventName {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self receiveUnityEvent:eventName];
        });
        return;
    }
    NSString *prefix = @"stationSelected:";
    NSString *zoomPrefix = @"viewportZoom:";
    if ([eventName isEqualToString:@"bridgeReady"]) {
        self.bridgeReady = YES;
        [self flushPendingMessages];
        return;
    }
    if ([eventName isEqualToString:@"datasetReady"]) {
#if DEBUG
        NSLog(@"[UNITYBASE1] Unity datasetReady callback received");
#endif
        return;
    }
    if ([eventName hasPrefix:prefix]) {
        NSString *stationID = [eventName substringFromIndex:prefix.length];
        if (stationID.length > 0 && self.stationSelectionHandler != nil) {
            self.stationSelectionHandler(stationID);
        }
        return;
    }
    if ([eventName hasPrefix:zoomPrefix]) {
        NSString *value = [eventName substringFromIndex:zoomPrefix.length];
        float ratio = value.floatValue;
        if (ratio > 0.0f && self.zoomRatioHandler != nil) {
            self.zoomRatioHandler(ratio);
        }
    }
}

- (void)receiveUnityNotification:(NSNotification *)notification {
    NSString *eventName = [notification.object isKindOfClass:NSString.class]
        ? (NSString *)notification.object
        : @"";
    [self receiveUnityEvent:eventName];
}

- (void)transitionToState:(TrainUnityFrameworkState)state {
    if (state != TrainUnityFrameworkStateRunning) {
        self.bridgeReady = NO;
        self.surfaceAttached = NO;
        self.attachAttempt = 0;
    }
    _state = state;
    if (self.stateHandler != nil) {
        self.stateHandler(state);
    }
}

#if TT_UNITY_FRAMEWORK_LINKED
- (void)unityDidUnload:(NSNotification *)notification {
    (void)notification;
    [self transitionToState:TrainUnityFrameworkStateUnloaded];
}

- (void)unityDidQuit:(NSNotification *)notification {
    (void)notification;
    [self transitionToState:TrainUnityFrameworkStateUnloaded];
}
#endif

@end
