/**
 * Copyright (c) 2015-present, Facebook, Inc.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */
#import <React/RCTComponent.h>
#import "DatePicker.h"

#import <React/RCTUtils.h>
#import <React/UIView+React.h>
#import <React/RCTConvert.h>
#import <React/RCTView.h>

@interface DatePicker () <UIGestureRecognizerDelegate>

@property (nonatomic, strong) CADisplayLink *wheelDisplayLink;
@property (nonatomic, copy) NSArray<NSValue *> *wheelOffsets;
@property (nonatomic) NSUInteger stillFrames;
@property (nonatomic, getter=isWheelInteractionActive) BOOL wheelInteractionActive;

@property (nonatomic, copy) RCTBubblingEventBlock onChange;
@property (nonatomic, assign) NSInteger reactMinuteInterval;

@end

@implementation DatePicker

-(void)setup {
    if(@available(iOS 13, *)) {
        self.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
    }
    if(@available(iOS 14, *)) {
        self.preferredDatePickerStyle = UIDatePickerStyleWheels;
    }
    self.calendar = [NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian];

    UILongPressGestureRecognizer *touch = [[UILongPressGestureRecognizer alloc]
        initWithTarget:self action:@selector(wheelTouchChanged:)];
    touch.minimumPressDuration = 0;
    touch.cancelsTouchesInView = NO;
    touch.delaysTouchesBegan = NO;
    touch.delaysTouchesEnded = NO;
    touch.delegate = self;
    [self addGestureRecognizer:touch];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}

- (void)wheelTouchChanged:(UILongPressGestureRecognizer *)touch {
    if (!self.observeWheelMotion || !self.onWheelStateChange) return;

    if (touch.state == UIGestureRecognizerStateBegan) {
        [self.wheelDisplayLink invalidate];
        self.wheelDisplayLink = nil;
        if (!self.wheelInteractionActive) {
            self.wheelInteractionActive = YES;
            self.onWheelStateChange(YES);
        }
    } else if (self.wheelInteractionActive &&
               (touch.state == UIGestureRecognizerStateEnded ||
                touch.state == UIGestureRecognizerStateCancelled ||
                touch.state == UIGestureRecognizerStateFailed)) {
        self.stillFrames = 0;
        self.wheelOffsets = nil;
        self.wheelDisplayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(checkWheelMotion)];
        [self.wheelDisplayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
}

- (BOOL)collectWheelOffsetsInView:(UIView *)view offsets:(NSMutableArray<NSValue *> *)offsets {
    BOOL moving = NO;
    if ([view isKindOfClass:UIScrollView.class]) {
        UIScrollView *scrollView = (UIScrollView *)view;
        [offsets addObject:[NSValue valueWithCGPoint:scrollView.contentOffset]];
        moving = scrollView.isTracking || scrollView.isDragging || scrollView.isDecelerating;
        if (@available(iOS 17.4, *)) {
            moving = moving || scrollView.isScrollAnimating;
        }
    }
    for (UIView *child in view.subviews) {
        if ([self collectWheelOffsetsInView:child offsets:offsets]) moving = YES;
    }
    return moving;
}

- (void)checkWheelMotion {
    NSMutableArray<NSValue *> *offsets = [NSMutableArray new];
    BOOL moving = [self collectWheelOffsetsInView:self offsets:offsets];
    // Give UIKit a frame to start its snap animation after the touch ends.
    self.stillFrames = !moving && [self.wheelOffsets isEqualToArray:offsets]
        ? self.stillFrames + 1 : 0;
    self.wheelOffsets = offsets;

    if (self.stillFrames < 2) return;

    [self stopCheckingWheelMotion];
    if (self.onWheelStateChange) self.onWheelStateChange(NO);
}

- (void)stopCheckingWheelMotion {
    [self.wheelDisplayLink invalidate];
    self.wheelDisplayLink = nil;
    self.wheelOffsets = nil;
    self.wheelInteractionActive = NO;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) [self stopCheckingWheelMotion];
}

#define UIColorFromRGB(rgbHex) [UIColor colorWithRed:((float)((rgbHex & 0xFF0000) >> 16))/255.0 green:((float)((rgbHex & 0xFF00) >> 8))/255.0 blue:((float)(rgbHex & 0xFF))/255.0 alpha:1.0]


- (UIColor *) colorFromHexCode:(NSString *)hexString {
    NSString *cleanString = [hexString stringByReplacingOccurrencesOfString:@"#" withString:@""];
    if([cleanString length] == 3) {
        cleanString = [NSString stringWithFormat:@"%@%@%@%@%@%@",
                       [cleanString substringWithRange:NSMakeRange(0, 1)],[cleanString substringWithRange:NSMakeRange(0, 1)],
                       [cleanString substringWithRange:NSMakeRange(1, 1)],[cleanString substringWithRange:NSMakeRange(1, 1)],
                       [cleanString substringWithRange:NSMakeRange(2, 1)],[cleanString substringWithRange:NSMakeRange(2, 1)]];
    }
    if([cleanString length] == 6) {
        cleanString = [cleanString stringByAppendingString:@"ff"];
    }
    
    unsigned int baseValue;
    [[NSScanner scannerWithString:cleanString] scanHexInt:&baseValue];
    
    float red = ((baseValue >> 24) & 0xFF)/255.0f;
    float green = ((baseValue >> 16) & 0xFF)/255.0f;
    float blue = ((baseValue >> 8) & 0xFF)/255.0f;
    float alpha = ((baseValue >> 0) & 0xFF)/255.0f;
    
    return [UIColor colorWithRed:red green:green blue:blue alpha:alpha];
}

- (void)removeTodayString {
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Wundeclared-selector"
    [self performSelector:@selector(setHighlightsToday:) withObject:[NSNumber numberWithBool:NO]];
    #pragma clang diagnostic pop
}

- (void)setTextColorProp:(NSString *)hexColor
{
    if(@available(iOS 13, *)) {

        // black text -> set light mode
        if([hexColor isEqualToString:@"#000000"]){
            self.overrideUserInterfaceStyle = UIUserInterfaceStyleLight;
        }

        // white text -> set dark mode
        else if([hexColor isEqualToString:@"#FFFFFF"] || [hexColor isEqualToString:@"#ffffff"]){
            self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        }
    }
}

- (void)setTimeZoneOffsetInMinutes:(NSString *)timeZoneOffsetInMinutes
{
    if([timeZoneOffsetInMinutes length] == 0){
        [self setTimeZone: nil];
    }
    else {
        NSNumber *timezoneMinutesInt = [NSNumber numberWithInt:[timeZoneOffsetInMinutes intValue]];
        [self setTimeZone:[RCTConvert NSTimeZone: timezoneMinutesInt]];
    }
}

@end

