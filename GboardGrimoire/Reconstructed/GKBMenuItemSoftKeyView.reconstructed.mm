// GKBMenuItemSoftKeyView.reset — reconstructed from Keyboard.ipa ARM64.
// NOT Google's original source. Only the verified reset method is implemented.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <string.h>

@interface GKBMenuItemSoftKeyView : UIView
- (UIView *)topDivider;
- (UIView *)trailingDivider;
- (UIView *)bottomDivider;
- (NSLayoutConstraint *)backgroundImageViewHeightConstraint;
- (NSLayoutConstraint *)checkmarkTrailingConstraint;
- (void)setCheckmarkTrailingConstraint:(NSLayoutConstraint *)constraint;
- (NSLayoutConstraint *)imageViewLeadingConstraint;
- (NSLayoutConstraint *)imageViewTrailingConstraint;
- (NSLayoutConstraint *)topDividerLeadingConstraint;
- (NSLayoutConstraint *)topDividerTrailingConstraint;
@end

static Ivar MGMenuItemIvar(GKBMenuItemSoftKeyView *view, const char *name) {
    return class_getInstanceVariable([view class], name);
}

static double MGMenuItemOriginalConstant(GKBMenuItemSoftKeyView *view, const char *name) {
    Ivar ivar = MGMenuItemIvar(view, name);
    if (!ivar) return -9728.004150390625;
    return *(double *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

@implementation GKBMenuItemSoftKeyView (ReconstructedReset)

- (void)reset {
    // IMP 0x10027151c.
    // Divider visibility.
    self.topDivider.hidden = NO;
    self.trailingDivider.hidden = YES;
    self.bottomDivider.hidden = YES;

    // Disable the optional background-height constraint.
    [self.backgroundImageViewHeightConstraint setActive:NO];

    // Restore the original checkmark trailing constraint when the menu
    // previously installed a temporary constraint.
    Ivar originalCheckmarkIvar =
        MGMenuItemIvar(self, "_originalCheckmarkTrailingConstraint");
    NSLayoutConstraint *originalCheckmark = originalCheckmarkIvar
        ? object_getIvar(self, originalCheckmarkIvar) : nil;

    if (originalCheckmark) {
        self.checkmarkTrailingConstraint.active = NO;
        [self setCheckmarkTrailingConstraint:originalCheckmark];
        self.checkmarkTrailingConstraint.active = YES;
    }

    // The binary uses 0xc0c3000088000000 as the unset/invalid sentinel for
    // these saved CGFloat values. Only values greater than that sentinel are
    // restored into their associated layout constraints.
    const double unsetSentinel = -9728.004150390625;

    double value = MGMenuItemOriginalConstant(self, "_originalImageViewLeadingConstant");
    if (value > unsetSentinel) self.imageViewLeadingConstraint.constant = value;

    value = MGMenuItemOriginalConstant(self, "_originalImageViewTrailingConstant");
    if (value > unsetSentinel) self.imageViewTrailingConstraint.constant = value;

    value = MGMenuItemOriginalConstant(self, "_originalDividerLeadingConstant");
    if (value > unsetSentinel) self.topDividerLeadingConstraint.constant = value;

    value = MGMenuItemOriginalConstant(self, "_originalDividerTrailingConstant");
    if (value > unsetSentinel) self.topDividerTrailingConstraint.constant = value;
}

@end
