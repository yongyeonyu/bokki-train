#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// The optional Unity host state is deliberately independent of Unity's
/// headers so this API can be compiled before a UnityFramework export exists.
typedef NS_ENUM(NSInteger, TrainUnityFrameworkState) {
    TrainUnityFrameworkStateUnavailable = 0,
    TrainUnityFrameworkStateStopped,
    TrainUnityFrameworkStateRunning,
    TrainUnityFrameworkStateUnloaded
};

typedef void (^TrainUnityStationSelectionHandler)(NSString *stationID);
typedef void (^TrainUnityFrameworkStateHandler)(TrainUnityFrameworkState state);
typedef void (^TrainUnityZoomRatioHandler)(float ratio);

/// Native boundary for the Train-only Unity export. The app owns data
/// acquisition and sends normalized JSON; Unity owns only the optional map.
/// This header remains usable when UnityFramework is not linked.
@interface TrainUnityFrameworkHost : NSObject

@property (nonatomic, readonly) TrainUnityFrameworkState state;
@property (nonatomic, readonly, getter=isFrameworkAvailable) BOOL frameworkAvailable;
@property (nonatomic, readonly, getter=isSurfaceAttached) BOOL surfaceAttached;
@property (nonatomic, readonly, getter=isBridgeReady) BOOL bridgeReady;
@property (nonatomic, copy, nullable) TrainUnityStationSelectionHandler stationSelectionHandler;
@property (nonatomic, copy, nullable) TrainUnityFrameworkStateHandler stateHandler;
@property (nonatomic, copy, nullable) TrainUnityZoomRatioHandler zoomRatioHandler;

- (BOOL)startFullScreenWithLaunchOptions:(nullable NSDictionary *)launchOptions;
- (BOOL)startEmbeddedInView:(UIView *)containerView
              launchOptions:(nullable NSDictionary *)launchOptions;
- (void)attachToView:(UIView *)containerView;
- (void)leaveEmbeddedView;
- (void)setPaused:(BOOL)paused;
- (void)showFullScreen;
- (void)unload;

- (void)sendDatasetJSON:(NSString *)json;
- (void)sendRealtimeJSON:(NSString *)json;
- (void)sendTrainProgressJSON:(NSString *)json;
- (void)selectStationID:(NSString *)stationID;
- (void)setDetailLevel:(NSString *)level;
- (void)sendViewportJSON:(NSString *)json;
- (void)sendMapCommand:(NSString *)command;
- (void)captureDiagnosticScreenshotNamed:(NSString *)fileName;

/// Called by the Unity C# bridge for native callbacks. The supported event
/// contracts are `stationSelected:<stationID>` and `viewportZoom:<ratio>`;
/// `datasetReady` is also accepted for diagnostics.
- (void)receiveUnityEvent:(NSString *)eventName;

@end

NS_ASSUME_NONNULL_END
