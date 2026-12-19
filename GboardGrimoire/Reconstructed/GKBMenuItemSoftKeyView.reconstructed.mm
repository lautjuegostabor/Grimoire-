// GKBMenuItemSoftKeyView.reset — reconstructed from Keyboard.ipa ARM64.
// NOT Google's original source. Verified awake/reset and column configuration methods.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <string.h>
#import <objc/message.h>

@interface GKBMenuItemSoftKeyView : UIView
- (UIView *)backgroundImageView;
- (NSLayoutConstraint *)backgroundImageViewBottomConstraint;
- (NSLayoutConstraint *)backgroundImageViewHeightConstraint;
- (void)setBackgroundImageViewHeightConstraint:(NSLayoutConstraint *)constraint;
- (UIView *)checkmark;
- (NSLayoutConstraint *)imageViewLeadingConstraint;
- (NSLayoutConstraint *)imageViewTrailingConstraint;
- (NSLayoutConstraint *)topDividerLeadingConstraint;
- (NSLayoutConstraint *)topDividerTrailingConstraint;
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

static id MGMenuItemGetObject(GKBMenuItemSoftKeyView *view, const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    return ivar ? object_getIvar(view, ivar) : nil;
}

static void MGMenuItemStoreObject(GKBMenuItemSoftKeyView *view,
                                  const char *name,
                                  id value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

static const double kGKBMenuItemUnsetConstant = -9728.004150390625;

static void MGMenuItemStoreDouble(GKBMenuItemSoftKeyView *view,
                                  const char *name,
                                  double value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    *(double *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar)) = value;
}

static double MGMenuItemReadDouble(GKBMenuItemSoftKeyView *view,
                                   const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return kGKBMenuItemUnsetConstant;
    return *(double *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

static void MGMenuItemCaptureConstantIfUnset(GKBMenuItemSoftKeyView *view,
                                               const char *storageIvar,
                                               NSLayoutConstraint *constraint) {
    if (MGMenuItemReadDouble(view, storageIvar) <= kGKBMenuItemUnsetConstant &&
        constraint) {
        MGMenuItemStoreDouble(view, storageIvar, constraint.constant);
    }
}

static void MGMenuItemConfigureImageHeight(GKBMenuItemSoftKeyView *view,
                                           CGFloat height) {
    [view.backgroundImageViewBottomConstraint setActive:NO];
    NSLayoutConstraint *heightConstraint =
        [view.backgroundImageView.heightAnchor constraintEqualToConstant:height];
    [view setBackgroundImageViewHeightConstraint:heightConstraint];
    [heightConstraint setActive:YES];
}

static Ivar MGMenuItemIvar(GKBMenuItemSoftKeyView *view, const char *name) {
    return class_getInstanceVariable([view class], name);
}

static double MGMenuItemOriginalConstant(GKBMenuItemSoftKeyView *view, const char *name) {
    Ivar ivar = MGMenuItemIvar(view, name);
    if (!ivar) return -9728.004150390625;
    return *(double *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

@implementation GKBMenuItemSoftKeyView (ReconstructedNibAndColumnSetup)

- (void)awakeFromNib {
    // IMP 0x1002714a4. Invoke super and initialize the four saved CGFloat
    // constants to the exact ARM64 sentinel 0xc0c3000088000000.
    [super awakeFromNib];
    MGMenuItemStoreDouble(self, "_originalImageViewLeadingConstant", kGKBMenuItemUnsetConstant);
    MGMenuItemStoreDouble(self, "_originalImageViewTrailingConstant", kGKBMenuItemUnsetConstant);
    MGMenuItemStoreDouble(self, "_originalDividerLeadingConstant", kGKBMenuItemUnsetConstant);
    MGMenuItemStoreDouble(self, "_originalDividerTrailingConstant", kGKBMenuItemUnsetConstant);
}

- (void)configureAsFirstColumnItemWithHeight:(CGFloat)height {
    // IMP 0x100271810.
    MGMenuItemConfigureImageHeight(self, height);
}

- (void)configureAsSecondColumnItemWithHeight:(CGFloat)height {
    // IMP 0x100271a60. Same constraint recipe as the first-column variant.
    MGMenuItemConfigureImageHeight(self, height);
}

- (void)configureAsFirstColumnItem {
    // IMP 0x1002718fc. Capture original trailing offsets once, zero them,
    // then reveal the trailing divider.
    MGMenuItemCaptureConstantIfUnset(
        self, "_originalImageViewTrailingConstant", self.imageViewTrailingConstraint);
    MGMenuItemCaptureConstantIfUnset(
        self, "_originalDividerTrailingConstant", self.topDividerTrailingConstraint);

    self.topDividerTrailingConstraint.constant = 0.0;
    self.imageViewTrailingConstraint.constant = 0.0;
    self.trailingDivider.hidden = NO;
}

- (void)configureFirstColumnCheckmarkTrailingConstraint {
    // IMP 0x100271c54. Keep the original constraint exactly once, replace it
    // with checkmark.trailing == topDivider.trailing - 10, then activate it.
    if (!MGMenuItemGetObject(self, "_originalCheckmarkTrailingConstraint")) {
        MGMenuItemStoreObject(self, "_originalCheckmarkTrailingConstraint",
                              self.checkmarkTrailingConstraint);
    }

    self.checkmarkTrailingConstraint.active = NO;
    NSLayoutConstraint *constraint =
        [self.checkmark.trailingAnchor constraintEqualToAnchor:self.topDivider.trailingAnchor
                                                      constant:-10.0];
    self.checkmarkTrailingConstraint = constraint;
    self.checkmarkTrailingConstraint.active = YES;
}

- (void)configureSecondColumnCheckmarkTrailingConstraint {
    // IMP 0x100271de8. As above, with the binary's -20 point offset.
    if (!MGMenuItemGetObject(self, "_originalCheckmarkTrailingConstraint")) {
        MGMenuItemStoreObject(self, "_originalCheckmarkTrailingConstraint",
                              self.checkmarkTrailingConstraint);
    }

    self.checkmarkTrailingConstraint.active = NO;
    NSLayoutConstraint *constraint =
        [self.checkmark.trailingAnchor constraintEqualToAnchor:self.topDivider.trailingAnchor
                                                      constant:-20.0];
    self.checkmarkTrailingConstraint = constraint;
    self.checkmarkTrailingConstraint.active = YES;
}

- (void)configureFirstSecondColumnItem {
    // IMP 0x100271f7c.
    self.topDivider.hidden = YES;
}

- (void)configureLastSecondColumnItem {
    // IMP 0x100271fc0.
    self.bottomDivider.hidden = NO;
}

@end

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
