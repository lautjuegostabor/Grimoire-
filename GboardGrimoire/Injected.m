#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <string.h>

// Visual-only injection into the existing Google Gboard keyboard extension.
// Original key views, layout, touch dispatch, and actions remain owned by Gboard.

static UIColor *MGColor(uint32_t rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0
                           green:((rgb >> 8) & 0xff) / 255.0
                            blue:(rgb & 0xff) / 255.0 alpha:1.0];
}
static UIColor *MGCanvasColor(void)      { return MGColor(0x292C37); }
static UIColor *MGKeyColor(void)         { return MGColor(0x373A47); }
static UIColor *MGKeyBorderColor(void)   { return MGColor(0x454958); }
static UIColor *MGTextColor(void)        { return MGColor(0xF0F1F5); }
static UIColor *MGMutedTextColor(void)   { return MGColor(0xC1C4D0); }
static UIColor *MGShiftColor(void)       { return MGColor(0x8D83F4); }
static UIColor *MGDeleteColor(void)      { return MGColor(0xF16F79); }

static void MGRegisterVolteRounded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class keyClass = NSClassFromString(@"GKBSoftKeyView");
        NSBundle *bundle = keyClass ? [NSBundle bundleForClass:keyClass] : [NSBundle mainBundle];
        NSString *fontPath = [bundle pathForResource:@"VolteRounded-Bold" ofType:@"ttf"];
        if (!fontPath.length) {
            NSString *fallback = [bundle.bundlePath stringByAppendingPathComponent:@"Resources/VolteRounded-Bold.ttf"];
            if ([[NSFileManager defaultManager] fileExistsAtPath:fallback]) fontPath = fallback;
        }
        if (!fontPath.length) {
            NSLog(@"[GboardGrimoire] Volte Rounded font not found in keyboard extension bundle");
            return;
        }

        CGDataProviderRef provider = CGDataProviderCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:fontPath]);
        if (!provider) return;
        CGFontRef font = CGFontCreateWithDataProvider(provider);
        if (font) {
            CFErrorRef error = NULL;
            BOOL registered = CTFontManagerRegisterGraphicsFont(font, &error);
            if (!registered && error) NSLog(@"[GboardGrimoire] Font registration: %@", CFBridgingRelease(error));
            else if (error) CFRelease(error);
            CGFontRelease(font);
        }
        CGDataProviderRelease(provider);
    });
}

static void MGCollectText(UIView *view, NSMutableArray<NSString *> *parts) {
    if (view.accessibilityLabel.length) [parts addObject:view.accessibilityLabel];
    if (view.accessibilityHint.length) [parts addObject:view.accessibilityHint];
    if ([view isKindOfClass:UILabel.class]) {
        NSString *text = ((UILabel *)view).text;
        if (text.length) [parts addObject:text];
    }
    for (UIView *child in view.subviews) MGCollectText(child, parts);
}

static NSString *MGKeySemantic(UIView *keyView) {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    MGCollectText(keyView, parts);

    // The actual glyph/title may live under hostView's nib root rather than
    // as a child of the logical key wrapper. Inspect that rendered hierarchy too.
    SEL hostViewSelector = NSSelectorFromString(@"hostView");
    UIView *hostView = [keyView respondsToSelector:hostViewSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(keyView, hostViewSelector)
        : nil;
    UIView *contentView = hostView.subviews.firstObject;
    if (contentView && contentView != keyView) MGCollectText(contentView, parts);

    NSString *text = [[[parts componentsJoinedByString:@" "] lowercaseString]
                      stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

    // Treat accessibility text as tokens/phrases, not arbitrary substrings.
    // This avoids false positives such as "go" inside "Google".
    NSString *normalized = [text stringByFoldingWithOptions:NSDiacriticInsensitiveSearch
                                                     locale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    NSMutableSet<NSString *> *tokens = [NSMutableSet set];
    NSCharacterSet *separators = [[NSCharacterSet alphanumericCharacterSet] invertedSet];
    for (NSString *part in [normalized componentsSeparatedByCharactersInSet:separators]) {
        if (part.length) [tokens addObject:part];
    }

    NSArray<NSString *> *shiftTerms = @[@"shift", @"mayuscula", @"mayusculas",
        @"caps", @"lock", @"uppercase", @"majuscule", @"gross", @"maiusc"];
    NSArray<NSString *> *deleteTerms = @[@"delete", @"backspace", @"borrar",
        @"eliminar", @"retroceso", @"effacer", @"supprimer", @"loschen",
        @"entfernen", @"cancella"];
    NSArray<NSString *> *spaceTerms = @[@"space", @"espacio", @"espace",
        @"leerzeichen", @"spatie"];
    NSArray<NSString *> *returnTerms = @[@"return", @"enter", @"intro",
        @"aceptar", @"enviar", @"search", @"buscar", @"done", @"next", @"send", @"go"];

    for (NSString *term in shiftTerms) if ([tokens containsObject:term]) return @"shift";
    for (NSString *term in deleteTerms) if ([tokens containsObject:term]) return @"delete";
    for (NSString *term in spaceTerms) if ([tokens containsObject:term]) return @"space";
    for (NSString *term in returnTerms) if ([tokens containsObject:term]) return @"return";
    return @"key";
}

static void MGStyleLabelsRecursively(UIView *view, BOOL muted) {
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        CGFloat size = label.font.pointSize > 0 ? label.font.pointSize : 18.0;
        UIFont *font = [UIFont fontWithName:@"VolteRounded-Bold" size:size];
        if (font) label.font = font;
        label.textColor = muted ? MGMutedTextColor() : MGTextColor();
        label.shadowColor = UIColor.clearColor;
    } else if ([view isKindOfClass:UIImageView.class]) {
        UIImageView *imageView = (UIImageView *)view;
        if (imageView.image.renderingMode == UIImageRenderingModeAlwaysTemplate) imageView.tintColor = MGTextColor();
    }
    for (UIView *child in view.subviews) MGStyleLabelsRecursively(child, muted);
}

static void MGApplyKeySurface(UIView *surface,
                                UIColor *fill,
                                UIColor *border,
                                CGFloat radius,
                                BOOL highlighted) {
    if (!surface) return;
    surface.backgroundColor = fill;
    surface.layer.cornerRadius = radius;
    if (@available(iOS 13.0, *)) surface.layer.cornerCurve = kCACornerCurveContinuous;
    surface.layer.borderWidth = 1.0;
    surface.layer.borderColor = border.CGColor;
    surface.layer.shadowColor = UIColor.blackColor.CGColor;
    surface.layer.shadowOpacity = highlighted ? 0.18 : 0.30;
    surface.layer.shadowRadius = highlighted ? 1.5 : 2.8;
    surface.layer.shadowOffset = CGSizeMake(0, highlighted ? 1.0 : 2.0);
    surface.layer.masksToBounds = NO;
    if (surface.bounds.size.width > 0 && surface.bounds.size.height > 0) {
        surface.layer.shadowPath =
            [UIBezierPath bezierPathWithRoundedRect:surface.bounds
                                      cornerRadius:radius].CGPath;
    }
}

static UIView *MGMenuSubview(UIView *root, SEL getter);

static void MGStyleKey(UIView *view, BOOL highlighted) {
    if (!view || ![NSStringFromClass(view.class) hasSuffix:@"SoftKeyView"]) return;

    NSString *semantic = MGKeySemantic(view);
    UIColor *fill = MGKeyColor();
    UIColor *border = MGKeyBorderColor();
    CGFloat radius = 11.0;

    if ([semantic isEqualToString:@"shift"]) {
        fill = MGShiftColor(); border = MGColor(0xA59DF9); radius = 15.0;
    } else if ([semantic isEqualToString:@"delete"]) {
        fill = MGDeleteColor(); border = MGColor(0xFA9299); radius = 15.0;
    } else if ([semantic isEqualToString:@"space"]) {
        fill = MGColor(0x343744); radius = 14.0;
    } else if ([semantic isEqualToString:@"return"]) {
        fill = MGColor(0x343744); radius = 13.0;
    }

    // Important: GKBSoftKeyView is a logical key wrapper. Its actual nib
    // content is hosted in hostView.subviews.firstObject, whose frame is
    // managed by Gboard's own layoutSublayersOfLayer:. Style that rendered
    // surface, not only the wrapper behind it.
    UIView *hostView = MGMenuSubview(view, NSSelectorFromString(@"hostView"));
    UIView *contentView = hostView.subviews.firstObject;
    UIView *renderedSurface = contentView ?: (hostView ?: view);

    if (hostView && hostView != view && renderedSurface != hostView) {
        hostView.backgroundColor = UIColor.clearColor;
    }
    if (renderedSurface != view) {
        view.backgroundColor = UIColor.clearColor;
    }
    MGApplyKeySurface(renderedSurface, fill, border, radius, highlighted);

    // Style both the rendered nib subtree and the wrapper's own metadata labels.
    if (renderedSurface != view) MGStyleLabelsRecursively(renderedSurface, [semantic isEqualToString:@"return"]);
    MGStyleLabelsRecursively(view, [semantic isEqualToString:@"return"]);
}

static UIView *MGMenuSubview(UIView *root, SEL getter) {
    if (![root respondsToSelector:getter]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(root, getter);
}

static void MGStylePopupSurface(UIView *view) {
    view.backgroundColor = MGColor(0x303340);
    view.layer.cornerRadius = 12.0;
    if (@available(iOS 13.0, *)) view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 0.75;
    view.layer.borderColor = MGKeyBorderColor().CGColor;
    // Keep clipping disabled so the popup's original shadow/effects remain visible.
    view.layer.masksToBounds = NO;
    MGStyleLabelsRecursively(view, NO);
}

static void MGStyleMenuItem(UIView *view) {
    view.backgroundColor = MGColor(0x303340);
    view.layer.cornerRadius = 9.0;
    if (@available(iOS 13.0, *)) view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 0.75;
    view.layer.borderColor = MGKeyBorderColor().CGColor;

    UIView *top = MGMenuSubview(view, NSSelectorFromString(@"topDivider"));
    UIView *trailing = MGMenuSubview(view, NSSelectorFromString(@"trailingDivider"));
    UIView *bottom = MGMenuSubview(view, NSSelectorFromString(@"bottomDivider"));
    UIView *checkmark = MGMenuSubview(view, NSSelectorFromString(@"checkmark"));
    UIImageView *backgroundImage = (UIImageView *)MGMenuSubview(
        view, NSSelectorFromString(@"backgroundImageView"));

    UIColor *dividerColor = MGColor(0x4B4F5E);
    top.backgroundColor = dividerColor;
    trailing.backgroundColor = dividerColor;
    bottom.backgroundColor = dividerColor;
    checkmark.backgroundColor = MGShiftColor();
    checkmark.layer.cornerRadius = 3.0;
    if (backgroundImage.image.renderingMode == UIImageRenderingModeAlwaysTemplate) {
        backgroundImage.tintColor = MGKeyColor();
    }
}

static void MGStyleKeyboardTree(UIView *root) {
    if (!root) return;
    NSString *className = NSStringFromClass(root.class);
    if ([className isEqualToString:@"GKBSoftKeyboardView"] ||
        [className isEqualToString:@"GKBSoftKeyboardViewWithFixedLayout"] ||
        [className isEqualToString:@"GKBSoftKeyboardFragmentView"]) root.backgroundColor = MGCanvasColor();
    if ([className isEqualToString:@"GKBKeyboardViewContainerView"]) root.backgroundColor = MGCanvasColor();
    if ([className isEqualToString:@"GKBMenuKeyboardView"]) root.backgroundColor = MGCanvasColor();
    if ([className isEqualToString:@"GKBFixedNumberCandidatesView"] ||
        [className isEqualToString:@"GKBCandidateViewHolder"] ||
        [className isEqualToString:@"GKBAdaptableCandidateView"]) {
        root.backgroundColor = MGCanvasColor();
        MGStyleLabelsRecursively(root, NO);
    }
    if ([className isEqualToString:@"GKBSoftKeyListView"]) {
        root.backgroundColor = UIColor.clearColor;
        if ([root isKindOfClass:UITableView.class]) {
            UITableView *table = (UITableView *)root;
            table.separatorStyle = UITableViewCellSeparatorStyleNone;
            table.backgroundColor = UIColor.clearColor;
            table.scrollEnabled = NO;
        }
    }
    if ([className isEqualToString:@"GKBSoftKeyCollectionView"] ||
        [className isEqualToString:@"GKBCollectionViewInKeyboard"]) {
        root.backgroundColor = UIColor.clearColor;
        if ([root isKindOfClass:UICollectionView.class]) {
            UICollectionView *collection = (UICollectionView *)root;
            collection.backgroundColor = UIColor.clearColor;
            collection.scrollIndicatorInsets = UIEdgeInsetsZero;
        }
    }
    if ([className isEqualToString:@"GKBMenuItemSoftKeyView"]) MGStyleMenuItem(root);
    if ([className isEqualToString:@"GKBBasicPopupView"]) {
        MGStylePopupSurface(root);
    }
    if ([className isEqualToString:@"GKBPopupBubbleWrapper"] ||
        [className isEqualToString:@"GKBSlidePopupView"] ||
        [className isEqualToString:@"GKBSelectorPopupView"] ||
        [className isEqualToString:@"GKBFlickGuidePopupView"]) {
        // These popup classes own custom shape/path/wing geometry. Keep their
        // surface layers untouched and theme only their text and template art.
        MGStyleLabelsRecursively(root, NO);
    }
    if ([className hasSuffix:@"SoftKeyView"] &&
        ![className isEqualToString:@"GKBMenuItemSoftKeyView"]) {
        MGStyleKey(root, NO);
    }
    for (UIView *child in root.subviews) MGStyleKeyboardTree(child);
}

static BOOL MGInstallSwizzle(Class target, SEL originalSelector, SEL replacementSelector) {
    if (!target) return NO;
    Method original = class_getInstanceMethod(target, originalSelector);
    Method replacement = class_getInstanceMethod(NSObject.class, replacementSelector);
    if (!original || !replacement) {
        NSLog(@"[GboardGrimoire] hook not found: %@ %@", NSStringFromClass(target), NSStringFromSelector(originalSelector));
        return NO;
    }

    const char *types = method_getTypeEncoding(original);
    const char *replacementTypes = method_getTypeEncoding(replacement);
    if (strcmp(types, replacementTypes) != 0) {
        NSLog(@"[GboardGrimoire] signature mismatch for %@", NSStringFromSelector(originalSelector));
        return NO;
    }

    // Per-class replacement avoids exchanging a shared inherited UIView/NSObject method object.
    IMP originalIMP = method_getImplementation(original);
    IMP replacementIMP = method_getImplementation(replacement);
    class_replaceMethod(target, replacementSelector, originalIMP, types);
    class_replaceMethod(target, originalSelector, replacementIMP, types);
    return YES;
}

@interface NSObject (GboardGrimoireHooks)
- (void)mg_setSoftKeyDef:(id)definition;
- (void)mg_setIsHighlighted:(BOOL)highlighted;
- (void)mg_layoutSublayersOfLayer:(CALayer *)layer;
- (void)mg_keyboardLayoutSubviews;
@end

@implementation NSObject (GboardGrimoireHooks)
- (void)mg_setSoftKeyDef:(id)definition {
    [self mg_setSoftKeyDef:definition];
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self, NO);
}
- (void)mg_setIsHighlighted:(BOOL)highlighted {
    [self mg_setIsHighlighted:highlighted];
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self, highlighted);
}
- (void)mg_layoutSublayersOfLayer:(CALayer *)layer {
    [self mg_layoutSublayersOfLayer:layer];
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self, NO);
}
- (void)mg_keyboardLayoutSubviews {
    [self mg_keyboardLayoutSubviews];
    if ([self isKindOfClass:UIView.class]) MGStyleKeyboardTree((UIView *)self);
}
@end

__attribute__((constructor)) static void MGInitializeGboardGrimoire(void) {
    @autoreleasepool {
        Class keyClass = NSClassFromString(@"GKBSoftKeyView");
        Class keyboardClass = NSClassFromString(@"GKBSoftKeyboardView");
        Class fragmentClass = NSClassFromString(@"GKBSoftKeyboardFragmentView");
        Class fixedLayoutClass = NSClassFromString(@"GKBSoftKeyboardViewWithFixedLayout");
        Class containerClass = NSClassFromString(@"GKBKeyboardViewContainerView");
        Class selectorPopupClass = NSClassFromString(@"GKBSelectorPopupView");
        Class slidePopupClass = NSClassFromString(@"GKBSlidePopupView");
        Class bubbleWrapperClass = NSClassFromString(@"GKBPopupBubbleWrapper");
        // Install each hook independently. A missing optional/private Gboard
        // class must not disable styling for every other class that is present.
        BOOL keyDef = keyClass
            ? MGInstallSwizzle(keyClass, @selector(setSoftKeyDef:), @selector(mg_setSoftKeyDef:))
            : NO;
        BOOL highlight = keyClass
            ? MGInstallSwizzle(keyClass, @selector(setIsHighlighted:), @selector(mg_setIsHighlighted:))
            : NO;
        BOOL layers = keyClass
            ? MGInstallSwizzle(keyClass, @selector(layoutSublayersOfLayer:), @selector(mg_layoutSublayersOfLayer:))
            : NO;
        BOOL keyboardLayout = keyboardClass
            ? MGInstallSwizzle(keyboardClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL fragmentLayout = fragmentClass
            ? MGInstallSwizzle(fragmentClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL fixedLayout = fixedLayoutClass
            ? MGInstallSwizzle(fixedLayoutClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL containerLayout = containerClass
            ? MGInstallSwizzle(containerClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL selectorPopupLayout = selectorPopupClass
            ? MGInstallSwizzle(selectorPopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL slidePopupLayout = slidePopupClass
            ? MGInstallSwizzle(slidePopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL bubblePopupLayout = bubbleWrapperClass
            ? MGInstallSwizzle(bubbleWrapperClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;

        MGRegisterVolteRounded();
        NSLog(@"[GboardGrimoire] hooks: keyDef=%d highlight=%d layers=%d keyboard=%d fragment=%d fixed=%d container=%d selectorPopup=%d slidePopup=%d bubblePopup=%d",
              keyDef, highlight, layers, keyboardLayout, fragmentLayout,
              fixedLayout, containerLayout, selectorPopupLayout, slidePopupLayout, bubblePopupLayout);
    }
}