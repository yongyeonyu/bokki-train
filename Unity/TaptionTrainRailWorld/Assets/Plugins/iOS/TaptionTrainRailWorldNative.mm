#import <Foundation/Foundation.h>

extern "C" void TaptionTrainRailWorldEvent(const char *eventName)
{
    if (eventName == nullptr) {
        return;
    }
    NSString *value = [NSString stringWithUTF8String:eventName];
    if (value.length == 0) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter]
            postNotificationName:@"TaptionTrainRailWorldEvent"
            object:value];
    });
}
