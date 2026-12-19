// GKBSoftKeyView — focused source reconstruction from ARM64 + runtime metadata.
// NOT Google's original source. Keep excluded from the Theos injection target.

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
- (int)keyCodeForPressAction;
- (CGRect)contentBounds;
- (CGRect)roundedRect:(CGRect)rect;
- (void)layoutSublayersOfLayer:(CALayer *)layer;
- (CGSize)sizeThatFits:(CGSize)size;
- (BOOL)isHighlighted;
- (void)setIsHighlighted:(BOOL)highlighted;
- (void)gkb_recursivelyRunBlockForAllSubViews:(void (^)(UIView *view))block;
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event;
@property (nonatomic, weak) UIView *hostView;
@property (nonatomic) CGFloat paddingLeft;
@property (nonatomic) CGFloat paddingTop;
@property (nonatomic) CGFloat paddingRight;
@property (nonatomic) CGFloat paddingBottom;
- (void)initializeIfNeeded;
- (void)clearContents;
- (void)reset;
- (void)resetView;
- (void)clearLabelAndIcons;
- (void)initView;
- (void)updateView;

- (CGRect)contentBounds {
    // IMP 0x10027de08:
    // Use hostView.bounds and inset it by the four stored padding values.
    CGRect bounds = self.hostView.bounds;
    CGFloat left = self.paddingLeft;
    CGFloat top = self.paddingTop;
    CGFloat right = self.paddingRight;
    CGFloat bottom = self.paddingBottom;
    return CGRectMake(CGRectGetMinX(bounds) + left,
                      CGRectGetMinY(bounds) + top,
                      CGRectGetWidth(bounds) - left - right,
                      CGRectGetHeight(bounds) - top - bottom);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    // IMP 0x10027deb8:
    // Hidden keys and keys without a softKeyDef return nil. Otherwise the
    // method returns self only when point lies inside self.bounds; it does
    // not delegate to UIView's normal recursive hitTest implementation.
    if (self.hidden || !self.softKeyDef) return nil;
    return CGRectContainsPoint(self.bounds, point) ? self : nil;
}


- (void)layoutSublayersOfLayer:(CALayer *)layer {
    // IMP 0x10027b62c.
    [super layoutSublayersOfLayer:layer];

    UIView *host = self.hostView;
    UIView *contentView = host.subviews.firstObject;
    CGRect targetFrame = [self roundedRect:self.contentBounds];
    if (!CGRectEqualToRect(contentView.frame, targetFrame)) {
        contentView.frame = targetFrame;
    }
}

- (CGSize)sizeThatFits:(CGSize)size {
    // IMP 0x10027df3c: delegate sizing to the host view's first subview.
    UIView *contentView = self.hostView.subviews.firstObject;
    return [contentView sizeThatFits:size];
}


- (CGRect)roundedRect:(CGRect)rect {
    // IMP 0x10027e1e0. The binary converts each coordinate to float, rounds
    // with FRINTA (ties away from zero), then converts back to CGFloat.
    CGFloat minX = round(CGRectGetMinX(rect));
    CGFloat minY = round(CGRectGetMinY(rect));
    CGFloat maxX = round(CGRectGetMaxX(rect));
    CGFloat maxY = round(CGRectGetMaxY(rect));
    return CGRectMake(minX, minY, maxX - minX, maxY - minY);
}

- (void)setIsHighlighted:(BOOL)highlighted {
    // IMP 0x10027dc5c. If the state changes, propagate setHighlighted:
    // to descendants that support it, then store _isHighlighted.
    if (self.isHighlighted == highlighted) return;

    [self gkb_recursivelyRunBlockForAllSubViews:^(UIView *view) {
        SEL selector = NSSelectorFromString(@"setHighlighted:");
        if (![view respondsToSelector:selector]) return;

        NSMethodSignature *signature = [view methodSignatureForSelector:selector];
        if (!signature) return;
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
        invocation.selector = selector;
        invocation.target = view;
        BOOL value = highlighted;
        [invocation setArgument:&value atIndex:2];
        [invocation invoke];
    }];

    Ivar highlightedIvar = class_getInstanceVariable(GKBSoftKeyView.class, "_isHighlighted");
    if (highlightedIvar) {
        uint8_t *bytes = (uint8_t *)(__bridge void *)self;
        *(BOOL *)(bytes + ivar_getOffset(highlightedIvar)) = highlighted;
    }
}

@end

@interface GKBLanguageID : NSObject
+ (instancetype)currentLanguage;
- (NSString *)displayName;
@end

extern NSString *_GKBLocalizedKeyboardString(NSString *input);

static id MGSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}
static NSInteger MGSendInteger(id object, SEL selector, NSInteger fallback) {
    if (!object || ![object respondsToSelector:selector]) return fallback;
    return ((NSInteger (*)(id, SEL))objc_msgSend)(object, selector);
}
static BOOL MGSendBool(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(object, selector);
}
static BOOL MGReadBoolIvar(id object, const char *name, BOOL fallback) {
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (!ivar) ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return fallback;
    const uint8_t *bytes = (const uint8_t *)(__bridge const void *)object;
    return *(const BOOL *)(bytes + ivar_getOffset(ivar));
}

@implementation GKBSoftKeyView (ReconstructedDefinitionAndAccessibility)

- (int)keyCodeForPressAction {
    // IMP 0x10027b760:
    // softKeyDef.actionsArray -> first action whose action == 2 ->
    // keyDatasArray.firstObject -> hasKeyCode -> keyCode.
    // The original method returns 0 when there is no matching key code.
    id definition = self.softKeyDef;
    NSArray *actions = MGSendObject(definition, @selector(actionsArray));
    for (id actionDefinition in actions) {
        if (MGSendInteger(actionDefinition, @selector(action), -1) != 2) continue;
        NSArray *keyDataItems = MGSendObject(actionDefinition, NSSelectorFromString(@"keyDatasArray"));
        id firstKeyData = MGSendObject(keyDataItems, @selector(firstObject));
        if (!MGSendBool(firstKeyData, @selector(hasKeyCode))) continue;
        return (int)MGSendInteger(firstKeyData, @selector(keyCode), 0);
    }
    return 0;
}

- (void)setSoftKeyDef:(id)newDefinition {
    // IMP 0x10027b944.
    [self initializeIfNeeded];

    id currentDefinition = self.softKeyDef;
    BOOL initialized = MGReadBoolIvar(self, "_initialized", YES);
    if (!initialized && currentDefinition == newDefinition) return;

    if (!newDefinition) {
        [self clearContents];
        [self initView];
        return;
    }

    NSString *identifier = MGSendObject(newDefinition, @selector(id_p));
    if ([identifier isEqualToString:@"softkey_empty"]) {
        [self reset];
        [self initView];
        return;
    }

    if (currentDefinition) {
        NSString *oldLayout = MGSendObject(currentDefinition, @selector(layout));
        NSString *newLayout = MGSendObject(newDefinition, @selector(layout));
        BOOL sameLayout = [oldLayout isEqualToString:newLayout];

        if (sameLayout) {
            [self clearLabelAndIcons];
            self.softKeyDef = newDefinition;
            [self updateView];
        } else {
            [self resetView];
            self.softKeyDef = newDefinition;
            [self initView];
        }
    } else {
        [self resetView];
        self.softKeyDef = newDefinition;
        [self initView];
    }
}

- (NSString *)accessibilityLabel {
    // IMP 0x10027bae4.
    id definition = self.softKeyDef;
    NSString *description = MGSendObject(definition, @selector(contentDescription));

    if (description.length > 0) {
        NSString *localized = _GKBLocalizedKeyboardString(description);
        NSString *identifier = MGSendObject(definition, @selector(id_p));
        if ([identifier isEqualToString:@"softkey_lm_download_prompt"]) {
            NSString *languageName = [[GKBLanguageID currentLanguage] displayName];
            return [NSString stringWithFormat:localized, languageName];
        }
        return localized;
    }

    NSArray *labels = MGSendObject(definition, @selector(labelsArray));
    id firstLabel = MGSendObject(labels, @selector(firstObject));
    return MGSendObject(firstLabel, @selector(value));
}

- (NSString *)accessibilityHint {
    // IMP 0x10027bca0.
    id definition = self.softKeyDef;
    NSString *hint = MGSendObject(definition, @selector(contentHint));
    if (hint.length == 0) return nil;
    return _GKBLocalizedKeyboardString(hint);
}

@end
