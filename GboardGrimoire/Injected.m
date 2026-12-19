#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>

// Injection module for the ORIGINAL Gboard keyboard extension.
// Runtime class/selector names were verified in Keyboard.ipa's ObjC metadata.

static UIColor *MGColor(uint32_t rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0
                           green:((rgb >> 8) & 0xff) / 255.0
                            blue:(rgb & 0xff) / 255.0 alpha:1.0];
}
static UIColor *MGCanvasColor(void) { return MGColor(0x292C37); }
static UIColor *MGKeyColor(void) { return MGColor(0x373A47); }
static UIColor *MGKeyBorderColor(void) { return MGColor(0x454958); }
static UIColor *MGTextColor(void) { return MGColor(0xF0F1F5); }
static UIColor *MGMutedTextColor(void) { return MGColor(0xC1C4D0); }
static UIColor *MGShiftColor(void) { return MGColor(0x8D83F4); }
static UIColor *MGDeleteColor(void) { return MGColor(0xF16F79); }

static void MGRegisterVolteRounded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *fontPath = [[NSBundle mainBundle] pathForResource:@"VolteRounded-Bold" ofType:@"ttf"];
        if (!fontPath.length) {
            NSString *resourcePath = [[[NSBundle mainBundle] bundlePath] stringByAppendingPathComponent:@"Resources/VolteRounded-Bold.ttf"];
            if ([[NSFileManager defaultManager] fileExistsAtPath:resourcePath]) fontPath = resourcePath;
        }
        if (!fontPath.length) {
            NSLog(@"[GboardGrimoire] Volte Rounded font resource not found in Gboard.appex");
            return;
        }
        CGDataProviderRef provider = CGDataProviderCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:fontPath]);
        if (!provider) return;
        CGFontRef font = CGFontCreateWithDataProvider(provider);
        if (font) {
            CFErrorRef error = NULL;
            CTFontManagerRegisterGraphicsFont(font, &error);
            if (error) CFRelease(error);
            CGFontRelease(font);
        }
        CGDataProviderRelease(provider);
    });
}

static NSString *MGNormalizedText(NSString *text) {
    if (![text isKindOfClass:NSString.class]) return @"";
    return [[text lowercaseString] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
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
    NSString *joined = MGNormalizedText([parts componentsJoinedByString:@" "]);
    if ([joined containsString:@"shift"] || [joined containsString:@"mayúsc"] || [joined containsString:@"caps lock"]) return @"shift";
    if ([joined containsString:@"delete"] || [joined containsString:@"backspace"] || [joined containsString:@"borrar"]) return @"delete";
    if ([joined containsString:@"return"] || [joined containsString:@"intro"]) return @"return";
    if ([joined containsString:@"space"] || [joined containsString:@"espacio"]) return @"space";
    return @"key";
}

static void MGStyleLabelsRecursively(UIView *view, BOOL muted) {
    MGRegisterVolteRounded();
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        CGFloat size = label.font.pointSize > 0 ? label.font.pointSize : 18.0;
        UIFont *font = [UIFont fontWithName:@"VolteRounded-Bold" size:size];
        if (font) label.font = font;
        label.textColor = muted ? MGMutedTextColor() : MGTextColor();
        label.shadowColor = UIColor.clearColor;
    } else if ([view isKindOfClass:UIImageView.class]) {
        UIImageView *imageView = (UIImageView *)view;
        imageView.tintColor = MGTextColor();
        if (imageView.image && imageView.image.renderingMode != UIImageRenderingModeAlwaysTemplate) {
            imageView.image = [imageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }
    }
    for (UIView *child in view.subviews) MGStyleLabelsRecursively(child, muted);
}

static void MGStyleKey(UIView *view) {
    if (!view || ![NSStringFromClass(view.class) hasSuffix:@"SoftKeyView"]) return;
    NSString *semantic = MGKeySemantic(view);
    UIColor *fill = MGKeyColor();
    UIColor *border = MGKeyBorderColor();
    CGFloat radius = 11.0;

    if ([semantic isEqualToString:@"shift"]) {
        fill = MGShiftColor(); border = MGColor(0xA59DF9); radius = 17.0;
    } else if ([semantic isEqualToString:@"delete"]) {
        fill = MGDeleteColor(); border = MGColor(0xFA9299); radius = 17.0;
    } else if ([semantic isEqualToString:@"space"]) {
        fill = MGColor(0x343744); radius = 15.0;
    } else if ([semantic isEqualToString:@"return"]) {
        fill = MGColor(0x343744); radius = 13.0;
    }

    view.backgroundColor = fill;
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = border.CGColor;
    view.layer.shadowColor = UIColor.blackColor.CGColor;
    view.layer.shadowOpacity = 0.28;
    view.layer.shadowRadius = 2.5;
    view.layer.shadowOffset = CGSizeMake(0, 2.0);
    view.layer.masksToBounds = NO;

    BOOL muted = [semantic isEqualToString:@"return"];
    MGStyleLabelsRecursively(view, muted);
}

static void MGStyleKeyboardTree(UIView *root) {
    if (!root) return;
    NSString *className = NSStringFromClass(root.class);
    if ([className isEqualToString:@"GKBSoftKeyboardView"] ||
        [className isEqualToString:@"GKBSoftKeyboardFragmentView"] ||
        [className isEqualToString:@"GKBSoftKeyboardViewWithFixedLayout"]) {
        root.backgroundColor = MGCanvasColor();
    }
    if ([className hasSuffix:@"SoftKeyView"]) MGStyleKey(root);
    for (UIView *child in root.subviews) MGStyleKeyboardTree(child);
}

static BOOL MGInstallSwizzle(Class target, SEL originalSelector, SEL replacementSelector) {
    if (!target) return NO;
    Method original = class_getInstanceMethod(target, originalSelector);
    Method replacementTemplate = class_getInstanceMethod(NSObject.class, replacementSelector);
    if (!original || !replacementTemplate) {
        NSLog(@"[GboardGrimoire] cannot hook %@ %@", NSStringFromClass(target), NSStringFromSelector(originalSelector));
        return NO;
    }
    IMP replacementIMP = method_getImplementation(replacementTemplate);
    const char *types = method_getTypeEncoding(original);
    if (!class_addMethod(target, replacementSelector, replacementIMP, types)) {
        NSLog(@"[GboardGrimoire] replacement already exists: %@", NSStringFromSelector(replacementSelector));
        return NO;
    }
    Method replacement = class_getInstanceMethod(target, replacementSelector);
    original = class_getInstanceMethod(target, originalSelector);
    method_exchangeImplementations(original, replacement);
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
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self);
}
- (void)mg_setIsHighlighted:(BOOL)highlighted {
    [self mg_setIsHighlighted:highlighted];
    if ([self isKindOfClass:UIView.class]) {
        UIView *view = (UIView *)self;
        MGStyleKey(view);
        view.transform = highlighted ? CGAffineTransformMakeScale(0.975, 0.975) : CGAffineTransformIdentity;
    }
}
- (void)mg_layoutSublayersOfLayer:(CALayer *)layer {
    [self mg_layoutSublayersOfLayer:layer];
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self);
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
            NSLog(@"[GboardGrimoire] Gboard UI classes not available; injection target may be wrong");
            return;
        }
        MGInstallSwizzle(keyClass, @selector(setSoftKeyDef:), @selector(mg_setSoftKeyDef:));
        MGInstallSwizzle(keyClass, @selector(setIsHighlighted:), @selector(mg_setIsHighlighted:));
        MGInstallSwizzle(keyClass, @selector(layoutSublayersOfLayer:), @selector(mg_layoutSublayersOfLayer:));
        MGInstallSwizzle(keyboardClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews));
        MGInstallSwizzle(fragmentClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews));
        MGRegisterVolteRounded();
        NSLog(@"[GboardGrimoire] visual hooks installed in original Gboard extension");
    }
}
