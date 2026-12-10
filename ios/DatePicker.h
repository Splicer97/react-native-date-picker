#import <UIKit/UIKit.h>
#import <React/RCTConvert.h>

@interface DatePicker : UIDatePicker

@property (nonatomic) BOOL observeWheelMotion;
@property (nonatomic, copy) void (^onWheelStateChange)(BOOL spinning);
@property (nonatomic, readonly, getter=isWheelInteractionActive) BOOL wheelInteractionActive;

- (void)setup;
- (void)setTextColorProp:(NSString *)hexColor;
- (void)setTimeZoneOffsetInMinutes:(NSString *)offset;

@end

