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
    NSString *text = [[[parts componentsJoinedByString:@" "] lowercaseString]
                      stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

    // Use Gboard's own accessibility text. Do not guess undocumented keyCode values.
    NSArray<NSString *> *shiftTerms = @[@"shift", @"mayúsc", @"mayusc", @"caps lock", @"uppercase",
                                        @"majuscule", @"groß", @"maiusc", @"maiúsc"];
    NSArray<NSString *> *deleteTerms = @[@"delete", @"backspace", @"borrar", @"eliminar", @"retroceso",
                                         @"effacer", @"supprimer", @"löschen", @"entfernen", @"cancella"];
    NSArray<NSString *> *spaceTerms = @[@"space", @"espacio", @"espace", @"leerzeichen", @"spatie"];
    NSArray<NSString *> *returnTerms = @[@"return", @"enter", @"intro", @"aceptar", @"enviar", @"search",
                                         @"buscar", @"done", @"next", @"send", @"go"];
    for (NSString *term in shiftTerms) if ([text containsString:term]) return @"shift";
    for (NSString *term in deleteTerms) if ([text containsString:term]) return @"delete";
    for (NSString *term in spaceTerms) if ([text containsString:term]) return @"space";
    for (NSString *term in returnTerms) if ([text containsString:term]) return @"return";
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

    view.backgroundColor = fill;
    view.layer.cornerRadius = radius;
    if (@available(iOS 13.0, *)) view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = border.CGColor;
    view.layer.shadowColor = UIColor.blackColor.CGColor;
    view.layer.shadowOpacity = highlighted ? 0.18 : 0.30;
    view.layer.shadowRadius = highlighted ? 1.5 : 2.8;
    view.layer.shadowOffset = CGSizeMake(0, highlighted ? 1.0 : 2.0);
    view.layer.masksToBounds = NO;
    if (view.bounds.size.width > 0 && view.bounds.size.height > 0) {
        view.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:view.bounds cornerRadius:radius].CGPath;
    }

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
    view.layer.masksToBounds = YES;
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
    if ([className isEqualToString:@"GKBBasicPopupView"] ||
        [className isEqualToString:@"GKBPopupBubbleWrapper"] ||
        [className isEqualToString:@"GKBSelectorPopupView"] ||
        [className isEqualToString:@"GKBFlickGuidePopupView"]) {
        MGStylePopupSurface(root);
    }
    if ([className isEqualToString:@"GKBSlidePopupView"] ||
        [className isEqualToString:@"GKBSelectorPopupView"]) {
        // Preserve the custom popup path/shape layer; style its text only.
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
        if (!keyClass || !keyboardClass || !fragmentClass) {
            NSLog(@"[GboardGrimoire] Gboard UI classes unavailable; check injection target");
            return;
        }

        BOOL keyDef = MGInstallSwizzle(keyClass, @selector(setSoftKeyDef:), @selector(mg_setSoftKeyDef:));
        BOOL highlight = MGInstallSwizzle(keyClass, @selector(setIsHighlighted:), @selector(mg_setIsHighlighted:));
        BOOL layers = MGInstallSwizzle(keyClass, @selector(layoutSublayersOfLayer:), @selector(mg_layoutSublayersOfLayer:));
        BOOL keyboardLayout = MGInstallSwizzle(keyboardClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews));
        BOOL fragmentLayout = MGInstallSwizzle(fragmentClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews));

        MGRegisterVolteRounded();
        NSLog(@"[GboardGrimoire] hooks: keyDef=%d highlight=%d layers=%d keyboard=%d fragment=%d",
              keyDef, highlight, layers, keyboardLayout, fragmentLayout);
    }
}