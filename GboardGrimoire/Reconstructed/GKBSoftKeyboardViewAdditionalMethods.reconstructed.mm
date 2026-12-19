// Additional GKBSoftKeyboardView methods reconstructed from Keyboard.ipa ARM64.
// This is analysis/reference source, not Google's original code and not part of
// the Theos injection target.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@class GKBSoftKeyView;
@class GKBSoftKeyDef;

@interface GKBSoftKeyboardView : UIView
- (NSMutableDictionary *)allSoftKeys;
- (NSDictionary<GKBSoftKeyDef *, NSValue *> *)layoutData;
@property (nonatomic, weak) id delegate;
@end

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) GKBSoftKeyDef *softKeyDef;
@property (nonatomic, weak) UIView *hostView;
- (CGRect)contentBounds;
@end

@implementation GKBSoftKeyboardView (ReconstructedInitializationAndLayoutData)

- (instancetype)initWithCoder:(NSCoder *)coder {
    // IMP 0x10027f128.
    // The original initializer sets no autoresizing-mask translation and
    // selects UIViewContentModeRedraw (the enum value passed is 3).
    self = [super initWithCoder:coder];
    if (!self) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.contentMode = UIViewContentModeRedraw;
    return self;
}

- (NSDictionary<GKBSoftKeyDef *, NSValue *> *)layoutData {
    // IMP 0x10027f894.
    // Produces a dictionary keyed by each visible key's softKeyDef. The value
    // is the key-view frame in keyboard coordinates, with its horizontal
    // origin centered on the host view's padded content bounds.
    [self layoutIfNeeded];

    NSMutableDictionary<GKBSoftKeyDef *, NSValue *> *result =
        [NSMutableDictionary dictionary];

    for (GKBSoftKeyView *keyView in self.allSoftKeys.allValues) {
        GKBSoftKeyDef *definition = keyView.softKeyDef;
        if (!definition || keyView.isHidden) continue;

        CGRect keyFrame = [keyView convertRect:keyView.bounds toView:self];
        UIView *hostView = keyView.hostView;
        CGRect hostContentBounds =
            [hostView convertRect:keyView.contentBounds toView:self];

        keyFrame.origin.x = CGRectGetMinX(hostContentBounds)
            + CGRectGetWidth(hostContentBounds) * 0.5
            - CGRectGetWidth(keyFrame) * 0.5;

        result[definition] = [NSValue valueWithCGRect:keyFrame];
    }

    return result;
}

@end

