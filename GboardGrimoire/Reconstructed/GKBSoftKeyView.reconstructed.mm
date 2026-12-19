// GKBSoftKeyView — source-level reconstruction from ARM64 + runtime metadata.
// NOT Google's original source. This file is reference/reconstruction code;
// it is intentionally excluded from the Theos injection target.

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
@property (nonatomic, weak) UIView *hostView;
@property (nonatomic) CGFloat paddingLeft;
@property (nonatomic) CGFloat paddingTop;
@property (nonatomic) CGFloat paddingRight;
@property (nonatomic) CGFloat paddingBottom;
- (int)keyCodeForPressAction;
- (CGRect)contentBounds;
- (CGRect)roundedRect:(CGRect)rect;
- (BOOL)isHighlighted;
- (void)setIsHighlighted:(BOOL)highlighted;
- (void)initializeIfNeeded;
- (void)clearView;
- (void)resetVisibility;
- (void)resetView;
- (void)clearContents;
- (void)reset;
- (void)clearLabelAndIcons;
- (NSDictionary *)idToViewDict;
- (UIView *)loadViewFromNibNamed:(NSString *)name;
- (UIImage *)imageNamed:(NSString *)name;
- (void)initSubViewsIDs;
- (void)initView;
- (void)updateView;
- (void)updateAccessibilityFromSoftKeyDefinition;
- (void)updateLabelsAndIconsFromSoftKeyDefinition;
- (void)applyViewAttributesFromSoftKeyDefinition;
- (void)gkb_recursivelyRunBlockForAllSubViews:(void (^)(UIView *view))block;
@end

@interface GKBLanguageID : NSObject
+ (instancetype)currentLanguage;
- (NSString *)displayName;
@end

extern NSString *_GKBLocalizedKeyboardString(NSString *input);
extern NSString *_GKBLocalizedForInputLanguageForCommonString(NSString *input);
extern NSString *_GKBLocalizedForInputLanguageForKeyboardString(NSString *input);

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
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return fallback;
    const uint8_t *bytes = (const uint8_t *)(__bridge const void *)object;
    return *(const BOOL *)(bytes + ivar_getOffset(ivar));
}

static void MGWriteBoolIvar(id object, const char *name, BOOL value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    uint8_t *bytes = (uint8_t *)(__bridge void *)object;
    *(BOOL *)(bytes + ivar_getOffset(ivar)) = value;
}

static id MGGetObjectIvar(id object, const char *name) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    return ivar ? object_getIvar(object, ivar) : nil;
}

static void MGSetObjectIvar(id object, const char *name, id value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

static UIView *MGFindSubviewByRestorationIdentifier(UIView *root, NSString *identifier) {
    if (!root || identifier.length == 0) return nil;
    if ([root.restorationIdentifier isEqualToString:identifier]) return root;

    NSMutableArray<UIView *> *pending = [NSMutableArray arrayWithArray:root.subviews];
    NSUInteger cursor = 0;
    while (cursor < pending.count) {
        UIView *view = pending[cursor++];
        if ([view.restorationIdentifier isEqualToString:identifier]) return view;
        if (view.subviews.count) [pending addObjectsFromArray:view.subviews];
    }
    return nil;
}

static void MGClearObjectIvar(id object, const char *name) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    objc_storeStrong(storage, nil);
}

@implementation GKBSoftKeyView (ReconstructedClearLabelAndIcons)

- (void)clearLabelAndIcons {
    // IMP 0x10027bec0. The label loop maps each label definition's key to
    // its view and clears views supporting setText:. The icon loop maps the
    // icon definition's key and clears UIImageView / UIButton image content.
    id definition = self.softKeyDef;
    NSArray *labels = MGSendObject(definition, @selector(labelsArray));
    NSDictionary *viewsByID = [self idToViewDict];

    for (id labelDefinition in labels) {
        NSString *key = MGSendObject(labelDefinition, @selector(key));
        UIView *labelView = key ? viewsByID[key] : nil;
        SEL setText = NSSelectorFromString(@"setText:");
        if ([labelView respondsToSelector:setText]) {
            ((void (*)(id, SEL, id))objc_msgSend)(labelView, setText, @"");
        }
    }

    NSArray *icons = MGSendObject(definition, @selector(iconsArray));
    if (!icons) {
        // IMP 0x10027bec0 nil-icons branch: replace the current definition
        // with a fresh GKBSoftKeyDef carrying the same layout identifier.
        Class keyDefinitionClass = NSClassFromString(@"GKBSoftKeyDef");
        id replacement = [[keyDefinitionClass alloc] init];
        id layout = MGSendObject(definition, @selector(layout));
        SEL setLayout = NSSelectorFromString(@"setLayout:");
        if ([replacement respondsToSelector:setLayout]) {
            ((void (*)(id, SEL, id))objc_msgSend)(replacement, setLayout, layout);
        }
        Ivar definitionIvar = class_getInstanceVariable([self class], "_softKeyDef");
        if (definitionIvar) {
            id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(definitionIvar));
            objc_storeStrong(storage, replacement);
        }
        return;
    }

    for (id iconDefinition in icons) {
        NSString *key = MGSendObject(iconDefinition, @selector(key));
        UIView *iconView = key ? viewsByID[key] : nil;
        if (!iconView) continue;

        if ([iconView isKindOfClass:UIImageView.class]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                iconView, @selector(setImage:), nil
            );
        } else if ([iconView isKindOfClass:UIButton.class]) {
            [(UIButton *)iconView setImage:nil forState:UIControlStateNormal];
            [(UIButton *)iconView setImage:nil forState:UIControlStateSelected];
        }
    }
}

@end

@implementation GKBSoftKeyView (ReconstructedGeometryAndHighlight)


- (void)initView {
    // IMP 0x10027c530. Create the default-attribute map, restore the key's
    // visible state unless it is the force-touch sentinel, apply the zero-width
    // sentinel constraint, and skip nib loading for the visible-empty sentinel.
    NSMutableDictionary *defaultAttributes = [NSMutableDictionary dictionary];
    Ivar attributesIvar = class_getInstanceVariable([self class], "_defaultAttributes");
    if (attributesIvar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(attributesIvar));
        objc_storeStrong(storage, defaultAttributes);
    }

    id definition = self.softKeyDef;
    NSString *identifier = MGSendObject(definition, @selector(id_p));

    if (![identifier isEqualToString:@"softkey_force_touch"]) {
        self.hidden = NO;
        [self.superview setNeedsLayout];
    }

    if ([identifier isEqualToString:@"softkey_zero_size"]) {
        NSLayoutConstraint *zeroWidth =
            [NSLayoutConstraint constraintWithItem:self
                                         attribute:NSLayoutAttributeWidth
                                         relatedBy:NSLayoutRelationEqual
                                            toItem:nil
                                         attribute:NSLayoutAttributeNotAnAttribute
                                        multiplier:1.0
                                          constant:0.0];
        Ivar widthIvar = class_getInstanceVariable([self class], "_widthConstraint");
        if (widthIvar) {
            id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(widthIvar));
            objc_storeStrong(storage, zeroWidth);
        }
        [self addConstraint:zeroWidth];
    }

    if ([identifier isEqualToString:@"softkey_visible_empty"]) return;

    NSString *layoutName = MGSendObject(definition, @selector(layout));
    UIView *contentView = [self loadViewFromNibNamed:layoutName];
    if (!contentView) return;

    contentView.translatesAutoresizingMaskIntoConstraints =
        (contentView.constraints.count != 0);
    contentView.autoresizingMask = UIViewAutoresizingNone;
    contentView.userInteractionEnabled = NO;
    [self.hostView addSubview:contentView];
    contentView.frame = self.contentBounds;

    [self initSubViewsIDs];
    [self updateView];
    [self setNeedsLayout];
}

- (void)initializeIfNeeded {
    // IMP 0x10027bd4c.
    if (MGReadBoolIvar(self, "_initialized", NO)) return;

    MGWriteBoolIvar(self, "_initialized", YES);
    MGWriteBoolIvar(self, "_initialHidden", self.hidden);
    MGWriteBoolIvar(self, "_contentsCleared", NO);

    NSString *identifier = self.restorationIdentifier;
    if (identifier.length > 0) {
        self.accessibilityIdentifier = identifier;
    }
}

- (void)resetView {
    // IMP 0x10027c314.
    // Clear the saved theme defaults and the identifier-to-view map, release
    // the active key definition, and clear the contents-cleared flag.
    NSMutableDictionary *defaults = MGGetObjectIvar(self, "_defaultAttributes");
    [defaults removeAllObjects];

    NSMutableDictionary *viewIndex = MGGetObjectIvar(self, "_idToViewMap");
    [viewIndex removeAllObjects];

    MGClearObjectIvar(self, "_softKeyDef");
    MGWriteBoolIvar(self, "_contentsCleared", NO);

    // The binary traverses hostView.subviews and removes each direct child.
    UIView *host = self.hostView;
    NSArray<UIView *> *hostSubviews = [host.subviews copy];
    for (UIView *subview in hostSubviews) {
        [subview removeFromSuperview];
    }

    NSLayoutConstraint *widthConstraint = MGGetObjectIvar(self, "_widthConstraint");
    if (widthConstraint) {
        [self removeConstraint:widthConstraint];
        MGClearObjectIvar(self, "_widthConstraint");
    }
}

- (void)resetVisibility {
    // IMP 0x10027c518: restore the visibility captured during initialization.
    self.hidden = MGReadBoolIvar(self, "_initialHidden", NO);
}

- (void)reset {
    // IMP 0x10027be14.
    [self resetView];
    [self resetVisibility];
    MGClearObjectIvar(self, "_softKeyDef");
}

- (void)clearView {
    // IMP 0x10027be5c.
    if (MGReadBoolIvar(self, "_contentsCleared", NO)) {
        [self reset];
    }
}

- (void)clearContents {
    // IMP 0x10027be7c.
    MGWriteBoolIvar(self, "_contentsCleared", YES);
    [self clearLabelAndIcons];
    [self resetVisibility];
}


- (CGRect)contentBounds {
    // IMP 0x10027de08. Inset hostView.bounds with the stored padding ivars.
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
    // IMP 0x10027deb8. Gboard's key view is itself the hit target; it does not
    // recurse into content subviews. Hidden/undefined keys never receive hits.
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
    // IMP 0x10027df3c: delegate sizing to hostView.subviews.firstObject.
    UIView *contentView = self.hostView.subviews.firstObject;
    return [contentView sizeThatFits:size];
}

- (CGRect)roundedRect:(CGRect)rect {
    // IMP 0x10027e1e0. The binary converts each edge to float, applies FRINTA
    // (nearest integer, ties away from zero), and converts back to CGFloat.
    CGFloat minX = round(CGRectGetMinX(rect));
    CGFloat minY = round(CGRectGetMinY(rect));
    CGFloat maxX = round(CGRectGetMaxX(rect));
    CGFloat maxY = round(CGRectGetMaxY(rect));
    return CGRectMake(minX, minY, maxX - minX, maxY - minY);
}

- (void)setIsHighlighted:(BOOL)highlighted {
    // IMP 0x10027dc5c. On a state change, propagate setHighlighted: to every
    // descendant implementing it, then store the new _isHighlighted value.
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

    Ivar ivar = class_getInstanceVariable(GKBSoftKeyView.class, "_isHighlighted");
    if (ivar) {
        uint8_t *bytes = (uint8_t *)(__bridge void *)self;
        *(BOOL *)(bytes + ivar_getOffset(ivar)) = highlighted;
    }
}

@end

@implementation GKBSoftKeyView (ReconstructedStoredPropertyAccessors)

- (id)softKeyDef {
    Ivar ivar = class_getInstanceVariable([self class], "_softKeyDef");
    return ivar ? object_getIvar(self, ivar) : nil;
}

- (BOOL)isHighlighted {
    return MGReadBoolIvar(self, "_isHighlighted", NO);
}

- (UIView *)hostView {
    Ivar ivar = class_getInstanceVariable([self class], "_hostView");
    if (!ivar) return nil;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    return objc_loadWeakRetained(storage);
}

- (void)setHostView:(UIView *)hostView {
    Ivar ivar = class_getInstanceVariable([self class], "_hostView");
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    objc_storeWeak(storage, hostView);
}

- (CGFloat)paddingLeft {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingLeft");
    return ivar ? *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) : 0.0;
}

- (void)setPaddingLeft:(CGFloat)value {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingLeft");
    if (ivar) *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) = value;
}

- (CGFloat)paddingTop {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingTop");
    return ivar ? *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) : 0.0;
}

- (void)setPaddingTop:(CGFloat)value {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingTop");
    if (ivar) *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) = value;
}

- (CGFloat)paddingRight {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingRight");
    return ivar ? *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) : 0.0;
}

- (void)setPaddingRight:(CGFloat)value {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingRight");
    if (ivar) *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) = value;
}

- (CGFloat)paddingBottom {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingBottom");
    return ivar ? *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) : 0.0;
}

- (void)setPaddingBottom:(CGFloat)value {
    Ivar ivar = class_getInstanceVariable([self class], "_paddingBottom");
    if (ivar) *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) = value;
}

@end

@implementation GKBSoftKeyView (ReconstructedNibAndSubviewIndex)

- (UIView *)loadViewFromNibNamed:(NSString *)name {
    // IMP 0x10027dff0. Prefer a predefined soft-key view. If none exists,
    // load the named nib from Gboard's keyboard bundle and return its first root.
    Class predefinedClass = NSClassFromString(@"GKBPredefinedSoftkeys");
    SEL predefinedSelector = NSSelectorFromString(@"softkeyViewNamed:");
    id predefined = nil;
    if ([predefinedClass respondsToSelector:predefinedSelector]) {
        predefined = ((id (*)(id, SEL, id))objc_msgSend)(
            predefinedClass, predefinedSelector, name
        );
    }
    if (predefined) return predefined;

    Class bundleClass = NSBundle.class;
    SEL keyboardBundleSelector = NSSelectorFromString(@"gkb_keyboardBundle");
    NSBundle *keyboardBundle = nil;
    if ([bundleClass respondsToSelector:keyboardBundleSelector]) {
        keyboardBundle = ((id (*)(id, SEL))objc_msgSend)(
            bundleClass, keyboardBundleSelector
        );
    }
    SEL loadNibSelector = @selector(loadNibNamed:owner:options:);
    NSArray *roots = [keyboardBundle loadNibNamed:name owner:self options:nil];
    (void)loadNibSelector;
    return roots.firstObject;
}

- (UIImage *)imageNamed:(NSString *)name {
    // IMP 0x10027e0e4: resolve images against Gboard's keyboard bundle, with
    // no explicit trait collection override.
    SEL keyboardBundleSelector = NSSelectorFromString(@"gkb_keyboardBundle");
    NSBundle *keyboardBundle = nil;
    if ([NSBundle respondsToSelector:keyboardBundleSelector]) {
        keyboardBundle = ((id (*)(id, SEL))objc_msgSend)(
            NSBundle.class, keyboardBundleSelector
        );
    }
    return [UIImage imageNamed:name
                       inBundle:keyboardBundle
  compatibleWithTraitCollection:nil];
}

- (NSDictionary *)idToViewDict {
    // IMP 0x10027e27c: return the stored identifier-to-subview map.
    Ivar ivar = class_getInstanceVariable([self class], "_idToViewMap");
    return ivar ? object_getIvar(self, ivar) : nil;
}

- (void)initSubViewsIDs {
    // IMP 0x10027c858. Build the lookup map with a breadth-first traversal:
    // begin with direct subviews, map each non-empty restorationIdentifier,
    // and append its children to the pending queue.
    NSMutableArray<UIView *> *pending = [NSMutableArray arrayWithArray:self.subviews];
    NSMutableDictionary<NSString *, UIView *> *index = [NSMutableDictionary dictionary];

    Ivar mapIvar = class_getInstanceVariable([self class], "_idToViewMap");
    if (mapIvar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(mapIvar));
        objc_storeStrong(storage, index);
    }

    while (pending.count > 0) {
        UIView *view = pending.firstObject;
        [pending removeObjectAtIndex:0];

        NSString *identifier = view.restorationIdentifier;
        if (identifier.length > 0) {
            index[identifier] = view;
        }

        if (view.subviews.count > 0) {
            [pending addObjectsFromArray:view.subviews];
        }
    }
}

@end

@implementation GKBSoftKeyView (ReconstructedAccessibilityTraits)

- (void)updateAccessibilityFromSoftKeyDefinition {
    // Verified slice of updateView IMP 0x10027ca3c. The binary sets:
    // contentTrait == 1 -> Button; otherwise KeyboardKey | PlaysSound.
    // Empty actionsArray adds NotEnabled. Every configured soft key becomes
    // an accessibility element.
    id definition = self.softKeyDef;
    NSInteger contentTrait = MGSendInteger(definition, @selector(contentTrait), 0);
    UIAccessibilityTraits traits = (contentTrait == 1)
        ? UIAccessibilityTraitButton
        : (UIAccessibilityTraitKeyboardKey | UIAccessibilityTraitPlaysSound);

    NSArray *actions = MGSendObject(definition, @selector(actionsArray));
    if (actions.count == 0) {
        traits |= UIAccessibilityTraitNotEnabled;
    }

    self.accessibilityTraits = traits;
    self.isAccessibilityElement = YES;
}

@end

@implementation GKBSoftKeyView (ReconstructedDefinitionAndAccessibility)

- (int)keyCodeForPressAction {
    // IMP 0x10027b760:
    // actionsArray -> action == 2 -> keyDatasArray.firstObject ->
    // hasKeyCode -> keyCode. The original returns 0 when no code is available.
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
    // The ARM64 branch tests _contentsCleared (offset CD8), not _initialized (CDC).
    BOOL contentsCleared = MGReadBoolIvar(self, "_contentsCleared", NO);
    if (!contentsCleared && currentDefinition == newDefinition) return;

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
        if ([oldLayout isEqualToString:newLayout]) {
            [self clearLabelAndIcons];
            MGSetObjectIvar(self, "_softKeyDef", newDefinition);
            [self updateView];
        } else {
            [self resetView];
            MGSetObjectIvar(self, "_softKeyDef", newDefinition);
            [self initView];
        }
    } else {
        [self resetView];
        MGSetObjectIvar(self, "_softKeyDef", newDefinition);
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


@implementation GKBSoftKeyView (ReconstructedContentRendering)

- (void)updateView {
    // IMP 0x10027ca3c — reconstructed orchestration.
    // The original starts by clearing _contentsCleared, updates all labels,
    // updates icon images/states, applies accessibility traits, and finally
    // reconciles viewAttributesArray against _defaultAttributes.
    //
    // The content renderer preserves existing UILabel attributed formatting,
    // follows the common/keyboard localization branches, and updates
    // UIImageView/UIButton assets. Attribute application is handled separately
    // so its saved-default map can be refined without changing the text path.
    MGWriteBoolIvar(self, "_contentsCleared", NO);
    [self updateLabelsAndIconsFromSoftKeyDefinition];
    [self applyViewAttributesFromSoftKeyDefinition];
}

- (void)updateLabelsAndIconsFromSoftKeyDefinition {
    // Verified content-rendering portion of updateView (IMP 0x10027ca3c).
    id definition = self.softKeyDef;
    if (!definition) return;

    MGWriteBoolIvar(self, "_contentsCleared", NO);

    NSString *keyIdentifier = MGSendObject(definition, @selector(id_p));
    if (![keyIdentifier isEqualToString:@"softkey_force_touch"]) {
        self.hidden = NO;
    }

    NSDictionary *viewsByID = [self idToViewDict];
    NSArray *labels = MGSendObject(definition, @selector(labelsArray));
    GKBLanguageID *language = [GKBLanguageID currentLanguage];

    for (id labelDefinition in labels) {
        id value = MGSendObject(labelDefinition, @selector(value));
        if (![value isKindOfClass:NSString.class]) {
            value = [value description] ?: @"";
        }

        NSString *labelKey = MGSendObject(labelDefinition, @selector(key));
        BOOL shouldLocalize = MGSendBool(labelDefinition, @selector(shouldLocalizeLabel));
        BOOL useCommonBundle = MGSendBool(labelDefinition, @selector(useCommonLocalizeBundle));

        NSString *text = (NSString *)value;
        if (shouldLocalize) {
            text = useCommonBundle
                ? _GKBLocalizedForInputLanguageForCommonString(text)
                : _GKBLocalizedForInputLanguageForKeyboardString(text);
        }

        // Gboard's language-model download prompt interpolates the current
        // language's display name into the localized prompt.
        if ([labelKey isEqualToString:@"softkey_lm_download_prompt"]) {
            NSString *languageName = [language displayName] ?: @"";
            text = [NSString stringWithFormat:text ?: @"", languageName];
        }

        UIView *labelView = labelKey ? viewsByID[labelKey] : nil;
        if (!labelView) continue;

        if ([labelView isKindOfClass:UILabel.class]) {
            UILabel *label = (UILabel *)labelView;
            NSAttributedString *existing = label.attributedText;
            if (existing.length > 0) {
                NSMutableAttributedString *updated =
                    [[NSMutableAttributedString alloc] initWithAttributedString:existing];
                [updated replaceCharactersInRange:NSMakeRange(0, updated.length)
                                       withString:text ?: @""];
                label.attributedText = updated;
            } else {
                label.text = text;
            }
        } else if ([labelView isKindOfClass:UIButton.class]) {
            UIButton *button = (UIButton *)labelView;
            [button setTitle:text forState:UIControlStateNormal];
            [button setTitle:text forState:UIControlStateSelected];
        } else {
            SEL setText = NSSelectorFromString(@"setText:");
            if ([labelView respondsToSelector:setText]) {
                ((void (*)(id, SEL, id))objc_msgSend)(labelView, setText, text ?: @"");
            }
        }
    }

    NSArray *icons = MGSendObject(definition, @selector(iconsArray));
    for (id iconDefinition in icons) {
        NSString *iconKey = MGSendObject(iconDefinition, @selector(key));
        NSString *imageName = MGSendObject(iconDefinition, @selector(value));
        UIView *iconView = iconKey ? viewsByID[iconKey] : nil;
        if (!iconView || imageName.length == 0) continue;

        // IMP 0x10027ca3c: the globe identifier switches to ic_settings
        // on devices for which GKBDeviceUtilities reports a chin.
        if ([iconKey isEqualToString:@"softkey_globe"] &&
            MGSendBool(NSClassFromString(@"GKBDeviceUtilities"),
                       @selector(isDeviceWithChin))) {
            imageName = @"ic_settings";
        }

        UIImage *image = [self imageNamed:imageName];
        if ([iconView isKindOfClass:UIImageView.class]) {
            ((UIImageView *)iconView).image = image;
        } else if ([iconView isKindOfClass:UIButton.class]) {
            UIButton *button = (UIButton *)iconView;
            [button setImage:image forState:UIControlStateNormal];
            [button setImage:image forState:UIControlStateSelected];
        } else {
            SEL setImage = NSSelectorFromString(@"setImage:");
            if ([iconView respondsToSelector:setImage]) {
                ((void (*)(id, SEL, id))objc_msgSend)(iconView, setImage, image);
            }
        }
    }

    [self updateAccessibilityFromSoftKeyDefinition];
}

- (void)applyViewAttributesFromSoftKeyDefinition {
    // IMP 0x10027ca3c. Keep the original value for every view/attribute pair
    // the first time Gboard applies an override. When a definition stops
    // declaring that pair, restore the saved value and remove the cache entry.
    id definition = self.softKeyDef;
    NSArray *viewAttributeDefinitions =
        MGSendObject(definition, @selector(viewAttributesArray));

    NSMutableDictionary *defaultsByView =
        MGGetObjectIvar(self, "_defaultAttributes");
    if (!defaultsByView) {
        defaultsByView = [NSMutableDictionary dictionary];
        MGSetObjectIvar(self, "_defaultAttributes", defaultsByView);
    }

    NSMutableSet *staleViewIDs =
        [NSMutableSet setWithArray:defaultsByView.allKeys];

    UIView *hostContent = self.hostView.subviews.firstObject;
    Class themeControllerClass = NSClassFromString(@"GKBThemeController");
    id themeController = MGSendObject(themeControllerClass, @selector(sharedInstance));
    SEL applyAttributeSelector = NSSelectorFromString(@"applyAttributeDef:forView:");

    for (id viewAttributeDefinition in viewAttributeDefinitions) {
        if (!MGSendBool(viewAttributeDefinition, @selector(hasViewId))) continue;

        id rawViewID = MGSendObject(viewAttributeDefinition, @selector(viewId));
        NSString *viewID = [rawViewID isKindOfClass:NSString.class]
            ? rawViewID : [rawViewID description];
        if (viewID.length == 0) continue;

        UIView *targetView =
            MGFindSubviewByRestorationIdentifier(hostContent, viewID);
        if (!targetView) continue;
        [staleViewIDs removeObject:viewID];

        NSMutableDictionary *savedDefaults = defaultsByView[viewID];
        if (![savedDefaults isKindOfClass:NSMutableDictionary.class]) {
            savedDefaults = [NSMutableDictionary dictionary];
            defaultsByView[viewID] = savedDefaults;
        }

        NSArray *attributeDefinitions =
            MGSendObject(viewAttributeDefinition, @selector(attributesArray));
        NSMutableSet *staleAttributeNames =
            [NSMutableSet setWithArray:savedDefaults.allKeys];

        for (id attributeDefinition in attributeDefinitions) {
            NSString *attributeName =
                MGSendObject(attributeDefinition, @selector(attributeName));
            if (attributeName.length == 0) continue;

            // Existing cache entry means this property has already had its
            // pre-theme value saved. Otherwise capture it now, using NSNull
            // to represent a nil KVC value.
            if (![savedDefaults.allKeys containsObject:attributeName]) {
                id originalValue = nil;
                @try {
                    originalValue = [targetView valueForKey:attributeName];
                } @catch (NSException *exception) {
                    NSLog(@"[GboardGrimoire] cannot read %@ on %@: %@",
                          attributeName, NSStringFromClass(targetView.class),
                          exception.reason);
                }
                savedDefaults[attributeName] = originalValue ?: NSNull.null;
            }

            [staleAttributeNames removeObject:attributeName];

            if ([themeController respondsToSelector:applyAttributeSelector]) {
                ((void (*)(id, SEL, id, id))objc_msgSend)(
                    themeController, applyAttributeSelector,
                    attributeDefinition, targetView
                );
            }
        }

        // Restore values whose attributes disappeared from this key's
        // current definition, then forget those saved defaults.
        for (NSString *attributeName in [staleAttributeNames allObjects]) {
            id originalValue = savedDefaults[attributeName];
            if (originalValue == NSNull.null) originalValue = nil;
            @try {
                [targetView setValue:originalValue forKey:attributeName];
            } @catch (NSException *exception) {
                NSLog(@"[GboardGrimoire] cannot restore %@ on %@: %@",
                      attributeName, NSStringFromClass(targetView.class),
                      exception.reason);
            }
            [savedDefaults removeObjectForKey:attributeName];
        }

        if (savedDefaults.count == 0) {
            [defaultsByView removeObjectForKey:viewID];
        }
    }

    // View IDs absent from the new definition are no longer themed. Restore
    // every saved KVC value before deleting their outer cache entry.
    for (NSString *viewID in [staleViewIDs allObjects]) {
        NSMutableDictionary *savedDefaults = defaultsByView[viewID];
        UIView *targetView =
            MGFindSubviewByRestorationIdentifier(hostContent, viewID);
        if (targetView) {
            for (NSString *attributeName in savedDefaults) {
                id originalValue = savedDefaults[attributeName];
                if (originalValue == NSNull.null) originalValue = nil;
                @try {
                    [targetView setValue:originalValue forKey:attributeName];
                } @catch (NSException *exception) {
                    NSLog(@"[GboardGrimoire] cannot restore %@ on %@: %@",
                          attributeName, NSStringFromClass(targetView.class),
                          exception.reason);
                }
            }
        }
        [defaultsByView removeObjectForKey:viewID];
    }
}

@end

