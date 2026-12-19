// GKBSoftKeyboardView layout notification — reconstructed from IMP
// 0x10027f828 in the original Keyboard.ipa extension executable.
// This method delegates layout-change notification; it does not lay out keys.

#import <UIKit/UIKit.h>

@protocol GKBSoftKeyboardViewDelegate <NSObject>
- (void)softKeyboardViewLayoutDidChange:(UIView *)keyboardView;
@end

@interface GKBSoftKeyboardView : UIView
@property (nonatomic, weak) id<GKBSoftKeyboardViewDelegate> delegate;
@end

@implementation GKBSoftKeyboardView (ReconstructedLayoutNotification)

- (void)layoutSubviews {
    [super layoutSubviews];

    id<GKBSoftKeyboardViewDelegate> delegate = self.delegate;
    if (delegate) {
        [delegate softKeyboardViewLayoutDidChange:self];
    }
}

@end
