#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <string.h>
#import <stdlib.h>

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
    // Prefer Gboard's stable protobuf key identifier over localized labels.
    // This keeps Shift/Delete/Space/Return colors consistent across languages.
    SEL definitionSelector = NSSelectorFromString(@"softKeyDef");
    id definition = [keyView respondsToSelector:definitionSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(keyView, definitionSelector)
        : nil;
    SEL identifierSelector = NSSelectorFromString(@"id_p");
    NSString *keyIdentifier = [definition respondsToSelector:identifierSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(definition, identifierSelector)
        : nil;
    if ([keyIdentifier isKindOfClass:NSString.class]) {
        if ([keyIdentifier isEqualToString:@"softkey_shift"] ||
            [keyIdentifier isEqualToString:@"softkey_shift_up"] ||
            [keyIdentifier isEqualToString:@"softkey_shift_lock"] ||
            [keyIdentifier isEqualToString:@"softkey_shift_morse"] ||
            [keyIdentifier isEqualToString:@"softkey_shift_up_morse"] ||
            [keyIdentifier isEqualToString:@"softkey_shift_lock_morse"]) {
            return @"shift";
        }
        if ([keyIdentifier isEqualToString:@"softkey_delete"] ||
            [keyIdentifier isEqualToString:@"softkey_delete_rtl"] ||
            [keyIdentifier isEqualToString:@"softkey_delete_caption"] ||
            [keyIdentifier isEqualToString:@"softkey_del"] ||
            [keyIdentifier isEqualToString:@"softkey_del_no_keycap"] ||
            [keyIdentifier isEqualToString:@"softkey_morse_del"] ||
            [keyIdentifier isEqualToString:@"softkey_number_delete"] ||
            [keyIdentifier isEqualToString:@"softkey_zhuyin_del"] ||
            [keyIdentifier isEqualToString:@"softkey_candidates_del"] ||
            [keyIdentifier isEqualToString:@"softkey_9keys_del"]) {
            return @"delete";
        }
        if ([keyIdentifier isEqualToString:@"softkey_space"] ||
            [keyIdentifier isEqualToString:@"softkey_space_no_keycap"] ||
            [keyIdentifier isEqualToString:@"softkey_space_with_label"] ||
            [keyIdentifier isEqualToString:@"softkey_space_with_label_mic"] ||
            [keyIdentifier isEqualToString:@"softkey_space_with_mic"] ||
            [keyIdentifier isEqualToString:@"softkey_9keys_space"] ||
            [keyIdentifier isEqualToString:@"softkey_9keys_space_with_mic"]) {
            return @"space";
        }
        if ([keyIdentifier hasPrefix:@"softkey_return_"]) {
            return @"return";
        }
        if ([keyIdentifier isEqualToString:@"softkey_globe"]) {
            return @"globe";
        }

        // All special action IDs extracted from this Gboard IPA are handled
        // above. Do not let a generic accessibility word (for example "go")
        // recolor an unrelated key whose definition already has a stable ID.
        return @"key";
    }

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

static BOOL MGKeyIsHighlighted(UIView *view) {
    SEL selector = NSSelectorFromString(@"isHighlighted");
    if (![view respondsToSelector:selector]) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(view, selector);
}

static BOOL MGKeyHasNoKeycap(UIView *keyView) {
    SEL definitionSelector = NSSelectorFromString(@"softKeyDef");
    id definition = [keyView respondsToSelector:definitionSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(keyView, definitionSelector)
        : nil;
    SEL identifierSelector = NSSelectorFromString(@"id_p");
    NSString *identifier = [definition respondsToSelector:identifierSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(definition, identifierSelector)
        : nil;
    return [identifier isKindOfClass:NSString.class] &&
           [identifier containsString:@"no_keycap"];
}

static void MGTintTemplateImagesRecursively(UIView *view, UIColor *tint) {
    if (!view) return;
    if ([view isKindOfClass:UIImageView.class]) {
        UIImageView *imageView = (UIImageView *)view;
        if (imageView.image.renderingMode == UIImageRenderingModeAlwaysTemplate) {
            imageView.tintColor = tint;
        }
    } else if ([view isKindOfClass:UIButton.class]) {
        UIButton *button = (UIButton *)view;
        UIImage *normalImage = [button imageForState:UIControlStateNormal];
        UIImage *selectedImage = [button imageForState:UIControlStateSelected];
        if (normalImage.renderingMode == UIImageRenderingModeAlwaysTemplate ||
            selectedImage.renderingMode == UIImageRenderingModeAlwaysTemplate) {
            button.tintColor = tint;
        }
    }
    for (UIView *child in view.subviews) {
        MGTintTemplateImagesRecursively(child, tint);
    }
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
        if (imageView.image.renderingMode == UIImageRenderingModeAlwaysTemplate) {
            imageView.tintColor = muted ? MGMutedTextColor() : MGTextColor();
        }
    } else if ([view isKindOfClass:UIButton.class]) {
        UIButton *button = (UIButton *)view;
        UIImage *normalImage = [button imageForState:UIControlStateNormal];
        UIImage *selectedImage = [button imageForState:UIControlStateSelected];
        if (normalImage.renderingMode == UIImageRenderingModeAlwaysTemplate ||
            selectedImage.renderingMode == UIImageRenderingModeAlwaysTemplate) {
            button.tintColor = muted ? MGMutedTextColor() : MGTextColor();
        }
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
    } else if ([semantic isEqualToString:@"space"] ||
               [semantic isEqualToString:@"globe"]) {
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
    BOOL noKeycap = MGKeyHasNoKeycap(view);

    if (hostView && hostView != view && renderedSurface != hostView) {
        hostView.backgroundColor = UIColor.clearColor;
    }
    if (renderedSurface != view) {
        view.backgroundColor = UIColor.clearColor;
    }
    if (noKeycap) {
        // Explicit no-keycap definitions intentionally omit the key surface.
        // Do not add a background, border or shadow over their original glyph.
        renderedSurface.backgroundColor = UIColor.clearColor;
        renderedSurface.layer.cornerRadius = 0.0;
        renderedSurface.layer.borderWidth = 0.0;
        renderedSurface.layer.borderColor = UIColor.clearColor.CGColor;
        renderedSurface.layer.shadowOpacity = 0.0;
        renderedSurface.layer.shadowRadius = 0.0;
        renderedSurface.layer.shadowOffset = CGSizeZero;
        renderedSurface.layer.shadowPath = nil;
        renderedSurface.layer.masksToBounds = NO;
    } else {
        MGApplyKeySurface(renderedSurface, fill, border, radius, highlighted);
    }

    // Style both the rendered nib subtree and the wrapper's own metadata labels.
    if (renderedSurface != view) MGStyleLabelsRecursively(renderedSurface, [semantic isEqualToString:@"return"]);
    MGStyleLabelsRecursively(view, [semantic isEqualToString:@"return"]);
    if (noKeycap && [semantic isEqualToString:@"delete"]) {
        MGTintTemplateImagesRecursively(renderedSurface, MGDeleteColor());
    }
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
    // Menu-item outlets are siblings of the background/divider views; style
    // their labels here because the generic tree walk does not color UILabels.
    MGStyleLabelsRecursively(view, NO);
    // Restore the menu tile's intended background tint after the recursive
    // label/icon pass, which uses the foreground tint for template images.
    if (backgroundImage.image.renderingMode == UIImageRenderingModeAlwaysTemplate) {
        backgroundImage.tintColor = MGKeyColor();
    }
}

static void MGStyleSelectorItem(UIView *view) {
    if (!view) return;

    // GKBSelectorItemView owns this view and toggles its hidden state itself.
    // Keep that selection behavior; only theme the visible highlight surface.
    UIView *highlight = MGMenuSubview(
        view, NSSelectorFromString(@"highlightedBackgroundView"));
    if (highlight) {
        highlight.backgroundColor = [MGShiftColor() colorWithAlphaComponent:0.22];
        highlight.layer.cornerRadius = 8.0;
        if (@available(iOS 13.0, *)) highlight.layer.cornerCurve = kCACornerCurveContinuous;
        highlight.layer.borderWidth = 0.75;
        highlight.layer.borderColor =
            [MGShiftColor() colorWithAlphaComponent:0.42].CGColor;
        highlight.layer.masksToBounds = YES;
    }

    MGStyleLabelsRecursively(view, NO);
}

static void MGStyleCandidateAnnotation(UIView *view) {
    if (!view) return;

    // The candidate is an image-backed label, not a UILabel itself. Its
    // primary text is exposed as innerLabel and the secondary gloss as
    // annotation; keep the host's background-image layer and style both.
    MGStyleLabelsRecursively(view, NO);

    UILabel *annotation = (UILabel *)MGMenuSubview(
        view, NSSelectorFromString(@"annotation"));
    if ([annotation isKindOfClass:UILabel.class]) {
        CGFloat size = annotation.font.pointSize > 0 ? annotation.font.pointSize : 12.0;
        UIFont *font = [UIFont fontWithName:@"VolteRounded-Bold" size:size];
        if (font) annotation.font = font;
        annotation.textColor = MGMutedTextColor();
        annotation.shadowColor = UIColor.clearColor;
    }
}

static void MGStyleKeyboardTree(UIView *root) {
    if (!root) return;
    NSString *className = NSStringFromClass(root.class);
    // Theme the complete GKBSoftKeyboardView family, including localized and
    // 9-key subclasses that do not use the base class's exact runtime name.
    Class softKeyboardClass = NSClassFromString(@"GKBSoftKeyboardView");
    if (softKeyboardClass && [root isKindOfClass:softKeyboardClass]) {
        root.backgroundColor = MGCanvasColor();
    }
    // Fragment views are independent UIView instances, not subclasses of
    // GKBSoftKeyboardView; keep their background in the same canvas theme.
    if ([className isEqualToString:@"GKBSoftKeyboardFragmentView"]) {
        root.backgroundColor = MGCanvasColor();
    }
    if ([className isEqualToString:@"GKBKeyboardViewContainerView"]) root.backgroundColor = MGCanvasColor();
    if ([className isEqualToString:@"GKBFixedNumberCandidatesView"] ||
        [className isEqualToString:@"GKBAdaptableCandidateView"]) {
        root.backgroundColor = MGCanvasColor();
        MGStyleLabelsRecursively(root, NO);
    }
    if ([className isEqualToString:@"GKBCandidateViewWithAnnotation"]) {
        MGStyleCandidateAnnotation(root);
    }
    if ([className isEqualToString:@"GKBCandidatesCollectionView"]) {
        // Cells can be rebuilt independently of the keyboard root; recolor
        // their current labels after UICollectionView finishes its own layout.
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
        [className isEqualToString:@"GKBCollectionViewInKeyboard"] ||
        [className isEqualToString:@"GKBCandidatesCollectionView"]) {
        root.backgroundColor = UIColor.clearColor;
        if ([root isKindOfClass:UICollectionView.class]) {
            UICollectionView *collection = (UICollectionView *)root;
            collection.backgroundColor = UIColor.clearColor;
            collection.scrollIndicatorInsets = UIEdgeInsetsZero;
        }
    }
    if ([className isEqualToString:@"GKBMenuItemSoftKeyView"]) MGStyleMenuItem(root);
    if ([className isEqualToString:@"GKBSelectorItemView"]) MGStyleSelectorItem(root);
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
        MGStyleKey(root, MGKeyIsHighlighted(root));
    }
    for (UIView *child in root.subviews) MGStyleKeyboardTree(child);
}

static BOOL MGIsGrimoireHookImplementation(IMP candidate) {
    if (!candidate) return NO;
    unsigned int methodCount = 0;
    Method *methods = class_copyMethodList(NSObject.class, &methodCount);
    BOOL isHook = NO;
    for (unsigned int index = 0; index < methodCount; index++) {
        const char *selectorName = sel_getName(method_getName(methods[index]));
        if (selectorName && strncmp(selectorName, "mg_", 3) == 0 &&
            method_getImplementation(methods[index]) == candidate) {
            isHook = YES;
            break;
        }
    }
    free(methods);
    return isHook;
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

    // A subclass may inherit a selector that an ancestor already replaced with
    // one of our wrappers. Aliasing that wrapper back onto the subclass would
    // make its dynamic [self mg_...] call resolve to the new alias and recurse.
    // Leave inherited hooks alone; the ancestor's wrapper already traverses
    // the complete child hierarchy after its original implementation returns.
    if (originalIMP == replacementIMP || MGIsGrimoireHookImplementation(originalIMP)) {
        NSLog(@"[GboardGrimoire] hook inherited from an already wrapped ancestor: %@ %@",
              NSStringFromClass(target), NSStringFromSelector(originalSelector));
        return NO;
    }

    class_replaceMethod(target, replacementSelector, originalIMP, types);
    class_replaceMethod(target, originalSelector, replacementIMP, types);
    return YES;
}

@interface NSObject (GboardGrimoireHooks)
- (void)mg_setSoftKeyDef:(id)definition;
- (void)mg_selectorPopupDidMoveToSuperview;
- (void)mg_selectorItemSetKeyData:(id)keyData;
- (void)mg_selectorItemSetHighlighted:(BOOL)highlighted;
- (void)mg_candidateAnnotationSetText:(id)text;
- (void)mg_configureForLanguageCount:(NSInteger)languageCount shouldShowOneHandMode:(BOOL)showOneHandMode width:(double)width height:(double)height;
- (void)mg_updateView;
- (void)mg_fragmentLayoutSubviews;
- (void)mg_fixedLayoutSubviews;
- (void)mg_setIsHighlighted:(BOOL)highlighted;
- (void)mg_layoutSublayersOfLayer:(CALayer *)layer;
- (void)mg_keyboardLayoutSubviews;
- (void)mg_layoutHelperSetSuperView:(UIView *)view;
- (void)mg_layoutHelperSetHeaderView:(UIView *)view;
- (void)mg_layoutHelperSetBodyView:(UIView *)view;
- (void)mg_layoutHelperSetPromoView:(UIView *)view;
- (void)mg_layoutHelperSetKeyboardHolder:(UIView *)view;
- (void)mg_layoutHelperSwitchToOneHandMode;
- (void)mg_layoutHelperCloseOneHandMode;
- (void)mg_layoutHelperChangeModeForOrientation:(NSInteger)orientation;
- (void)mg_layoutHelperSwitchToFullMode;
- (void)mg_layoutHelperSwitchToType:(NSInteger)type;
- (void)mg_layoutHelperSwitchOneHandModeDirection;
@end

// GKBKeyboardViewLayoutHelper is an NSObject controller, not a UIView. Its
// setters and mode switches install/rearrange view hierarchies, so restyle the
// holder/superview after Gboard completes each original operation.
static void MGStyleLayoutHelperHierarchy(id helper, UIView *changedView) {
    if (changedView) MGStyleKeyboardTree(changedView);
    Ivar rootIvar = class_getInstanceVariable([helper class], "_superView");
    UIView *root = rootIvar ? object_getIvar(helper, rootIvar) : nil;
    if (root) root.backgroundColor = MGCanvasColor();
    if (root && root != changedView) MGStyleKeyboardTree(root);

    const char *ivars[] = {
        "_headerViewHolder", "_bodyViewHolder", "_sidePanelHolder",
        "_promoViewHolder", "_keyboardHolder", "_headerView", "_bodyView", "_promoView"
    };
    for (NSUInteger i = 0; i < sizeof(ivars) / sizeof(ivars[0]); i++) {
        Ivar ivar = class_getInstanceVariable([helper class], ivars[i]);
        UIView *view = ivar ? object_getIvar(helper, ivar) : nil;
        if (view) view.backgroundColor = MGCanvasColor();
        if (view && view != root && view != changedView) MGStyleKeyboardTree(view);
    }
}

@implementation NSObject (GboardGrimoireHooks)
- (void)mg_setSoftKeyDef:(id)definition {
    [self mg_setSoftKeyDef:definition];
    if ([self isKindOfClass:UIView.class]) {
        MGStyleKey((UIView *)self, MGKeyIsHighlighted((UIView *)self));
    }
}
- (void)mg_updateView {
    // Reapply the visual layer after Gboard refreshes labels, images and attributes.
    [self mg_updateView];
    if ([self isKindOfClass:UIView.class]) {
        MGStyleKey((UIView *)self, MGKeyIsHighlighted((UIView *)self));
    }
}
- (void)mg_configureForLanguageCount:(NSInteger)languageCount
             shouldShowOneHandMode:(BOOL)showOneHandMode
                              width:(double)width
                             height:(double)height {
    // Run Gboard's full menu/constraints algorithm first. Only restyle the
    // resulting hierarchy; never replace its row/column geometry.
    [self mg_configureForLanguageCount:languageCount
               shouldShowOneHandMode:showOneHandMode
                                width:width
                               height:height];
    if ([self isKindOfClass:UIView.class]) {
        MGStyleKeyboardTree((UIView *)self);
    }
}
- (void)mg_selectorPopupDidMoveToSuperview {
    // The original attaches and populates selector cells, calculates their
    // paging/anchor geometry, and resolves the popup position. Do not replace
    // that path; style the completed hierarchy only after it returns.
    [self mg_selectorPopupDidMoveToSuperview];
    if ([self isKindOfClass:UIView.class]) MGStyleKeyboardTree((UIView *)self);
}
- (void)mg_selectorItemSetKeyData:(id)keyData {
    [self mg_selectorItemSetKeyData:keyData];
    if ([self isKindOfClass:UIView.class]) MGStyleSelectorItem((UIView *)self);
}
- (void)mg_selectorItemSetHighlighted:(BOOL)highlighted {
    [self mg_selectorItemSetHighlighted:highlighted];
    if ([self isKindOfClass:UIView.class]) MGStyleSelectorItem((UIView *)self);
}
- (void)mg_candidateAnnotationSetText:(id)text {
    [self mg_candidateAnnotationSetText:text];
    if ([self isKindOfClass:UIView.class]) MGStyleCandidateAnnotation((UIView *)self);
}
- (void)mg_setIsHighlighted:(BOOL)highlighted {
    [self mg_setIsHighlighted:highlighted];
    if ([self isKindOfClass:UIView.class]) MGStyleKey((UIView *)self, highlighted);
}
- (void)mg_layoutSublayersOfLayer:(CALayer *)layer {
    [self mg_layoutSublayersOfLayer:layer];
    if ([self isKindOfClass:UIView.class]) {
        MGStyleKey((UIView *)self, MGKeyIsHighlighted((UIView *)self));
    }
}
- (void)mg_keyboardLayoutSubviews {
    // Base GKBSoftKeyboardView owns this alias. Subclasses with their own
    // layoutSubviews use distinct aliases so super dispatch cannot recurse.
    [self mg_keyboardLayoutSubviews];
    if ([self isKindOfClass:UIView.class]) MGStyleKeyboardTree((UIView *)self);
}
- (void)mg_fragmentLayoutSubviews {
    [self mg_fragmentLayoutSubviews];
    if ([self isKindOfClass:UIView.class]) MGStyleKeyboardTree((UIView *)self);
}
- (void)mg_fixedLayoutSubviews {
    [self mg_fixedLayoutSubviews];
    if ([self isKindOfClass:UIView.class]) MGStyleKeyboardTree((UIView *)self);
}


- (void)mg_layoutHelperSetSuperView:(UIView *)view {
    [self mg_layoutHelperSetSuperView:view];
    MGStyleLayoutHelperHierarchy(self, view);
}
- (void)mg_layoutHelperSetHeaderView:(UIView *)view {
    [self mg_layoutHelperSetHeaderView:view];
    MGStyleLayoutHelperHierarchy(self, view);
}
- (void)mg_layoutHelperSetBodyView:(UIView *)view {
    [self mg_layoutHelperSetBodyView:view];
    MGStyleLayoutHelperHierarchy(self, view);
}
- (void)mg_layoutHelperSetPromoView:(UIView *)view {
    [self mg_layoutHelperSetPromoView:view];
    MGStyleLayoutHelperHierarchy(self, view);
}
- (void)mg_layoutHelperSetKeyboardHolder:(UIView *)view {
    [self mg_layoutHelperSetKeyboardHolder:view];
    MGStyleLayoutHelperHierarchy(self, view);
}
- (void)mg_layoutHelperSwitchToOneHandMode {
    [self mg_layoutHelperSwitchToOneHandMode];
    MGStyleLayoutHelperHierarchy(self, nil);
}
- (void)mg_layoutHelperCloseOneHandMode {
    [self mg_layoutHelperCloseOneHandMode];
    MGStyleLayoutHelperHierarchy(self, nil);
}
- (void)mg_layoutHelperChangeModeForOrientation:(NSInteger)orientation {
    [self mg_layoutHelperChangeModeForOrientation:orientation];
    MGStyleLayoutHelperHierarchy(self, nil);
}
- (void)mg_layoutHelperSwitchToFullMode {
    [self mg_layoutHelperSwitchToFullMode];
    MGStyleLayoutHelperHierarchy(self, nil);
}
- (void)mg_layoutHelperSwitchToType:(NSInteger)type {
    [self mg_layoutHelperSwitchToType:type];
    MGStyleLayoutHelperHierarchy(self, nil);
}
- (void)mg_layoutHelperSwitchOneHandModeDirection {
    [self mg_layoutHelperSwitchOneHandModeDirection];
    MGStyleLayoutHelperHierarchy(self, nil);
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
        Class selectorItemClass = NSClassFromString(@"GKBSelectorItemView");
        Class candidateAnnotationClass = NSClassFromString(@"GKBCandidateViewWithAnnotation");
        Class slidePopupClass = NSClassFromString(@"GKBSlidePopupView");
        Class bubbleWrapperClass = NSClassFromString(@"GKBPopupBubbleWrapper");
        Class layoutHelperClass = NSClassFromString(@"GKBKeyboardViewLayoutHelper");
        Class menuClass = NSClassFromString(@"GKBMenuKeyboardView");
        Class menuItemClass = NSClassFromString(@"GKBMenuItemSoftKeyView");
        Class softKeyListClass = NSClassFromString(@"GKBSoftKeyListView");
        Class softKeyCollectionClass = NSClassFromString(@"GKBSoftKeyCollectionView");
        Class candidatesCollectionClass = NSClassFromString(@"GKBCandidatesCollectionView");
        Class candidateClass = NSClassFromString(@"GKBFixedNumberCandidatesView");
        Class adaptableCandidateClass = NSClassFromString(@"GKBAdaptableCandidateView");
        Class basicPopupClass = NSClassFromString(@"GKBBasicPopupView");
        Class flickPopupClass = NSClassFromString(@"GKBFlickGuidePopupView");
        // Install each hook independently. A missing optional/private Gboard
        // class must not disable styling for every other class that is present.
        BOOL keyDef = keyClass
            ? MGInstallSwizzle(keyClass, @selector(setSoftKeyDef:), @selector(mg_setSoftKeyDef:))
            : NO;
        BOOL keyContent = keyClass
            ? MGInstallSwizzle(keyClass, NSSelectorFromString(@"updateView"), @selector(mg_updateView))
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
            ? MGInstallSwizzle(fragmentClass, @selector(layoutSubviews), @selector(mg_fragmentLayoutSubviews))
            : NO;
        BOOL fixedLayout = fixedLayoutClass
            ? MGInstallSwizzle(fixedLayoutClass, @selector(layoutSubviews), @selector(mg_fixedLayoutSubviews))
            : NO;
        BOOL containerLayout = containerClass
            ? MGInstallSwizzle(containerClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL selectorPopupLayout = selectorPopupClass
            ? MGInstallSwizzle(selectorPopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL selectorPopupAttached = selectorPopupClass
            ? MGInstallSwizzle(selectorPopupClass, @selector(didMoveToSuperview), @selector(mg_selectorPopupDidMoveToSuperview))
            : NO;
        BOOL selectorItemKeyData = selectorItemClass
            ? MGInstallSwizzle(selectorItemClass, NSSelectorFromString(@"setKeyData:"), @selector(mg_selectorItemSetKeyData:))
            : NO;
        BOOL selectorItemHighlight = selectorItemClass
            ? MGInstallSwizzle(selectorItemClass, NSSelectorFromString(@"setHighlighted:"), @selector(mg_selectorItemSetHighlighted:))
            : NO;
        BOOL candidateAnnotationText = candidateAnnotationClass
            ? MGInstallSwizzle(candidateAnnotationClass, NSSelectorFromString(@"setText:"), @selector(mg_candidateAnnotationSetText:))
            : NO;
        BOOL slidePopupLayout = slidePopupClass
            ? MGInstallSwizzle(slidePopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL bubblePopupLayout = bubbleWrapperClass
            ? MGInstallSwizzle(bubbleWrapperClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        // GKBMenuKeyboardView does not implement layoutSubviews: it inherits
        // the already-swizzled GKBSoftKeyboardView implementation. Installing
        // a second alias here would resolve back to the parent wrapper and recurse.
        // The inherited hook styles the menu tree; its configuration hook below
        // restyles the tree after Gboard rebuilds the language/one-hand layout.
        BOOL menuLayout = keyboardLayout;
        BOOL menuConfiguration = menuClass
            ? MGInstallSwizzle(menuClass,
                NSSelectorFromString(@"configureForLanguageCount:shouldShowOneHandMode:width:height:"),
                @selector(mg_configureForLanguageCount:shouldShowOneHandMode:width:height:))
            : NO;
        BOOL menuItemLayout = menuItemClass
            ? MGInstallSwizzle(menuItemClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL softKeyListLayout = softKeyListClass
            ? MGInstallSwizzle(softKeyListClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL softKeyCollectionLayout = softKeyCollectionClass
            ? MGInstallSwizzle(softKeyCollectionClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL candidatesCollectionLayout = candidatesCollectionClass
            ? MGInstallSwizzle(candidatesCollectionClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL candidateLayout = candidateClass
            ? MGInstallSwizzle(candidateClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL adaptableCandidateLayout = adaptableCandidateClass
            ? MGInstallSwizzle(adaptableCandidateClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL basicPopupLayout = basicPopupClass
            ? MGInstallSwizzle(basicPopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL flickPopupLayout = flickPopupClass
            ? MGInstallSwizzle(flickPopupClass, @selector(layoutSubviews), @selector(mg_keyboardLayoutSubviews))
            : NO;
        BOOL layoutHelperSuperView = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(setSuperView:), @selector(mg_layoutHelperSetSuperView:))
            : NO;
        BOOL layoutHelperHeader = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(setHeaderView:), @selector(mg_layoutHelperSetHeaderView:))
            : NO;
        BOOL layoutHelperBody = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(setBodyView:), @selector(mg_layoutHelperSetBodyView:))
            : NO;
        BOOL layoutHelperPromo = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(setPromoView:), @selector(mg_layoutHelperSetPromoView:))
            : NO;
        BOOL layoutHelperHolder = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(setKeyboardHolder:), @selector(mg_layoutHelperSetKeyboardHolder:))
            : NO;
        BOOL layoutHelperOneHand = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(switchToOneHandMode), @selector(mg_layoutHelperSwitchToOneHandMode))
            : NO;
        BOOL layoutHelperClose = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(closeOneHandMode), @selector(mg_layoutHelperCloseOneHandMode))
            : NO;
        BOOL layoutHelperOrientation = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(changeModeForOrientation:), @selector(mg_layoutHelperChangeModeForOrientation:))
            : NO;
        BOOL layoutHelperFull = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(switchToFullMode), @selector(mg_layoutHelperSwitchToFullMode))
            : NO;
        BOOL layoutHelperType = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(switchToType:), @selector(mg_layoutHelperSwitchToType:))
            : NO;
        BOOL layoutHelperDirection = layoutHelperClass
            ? MGInstallSwizzle(layoutHelperClass, @selector(switchOneHandModeDirection), @selector(mg_layoutHelperSwitchOneHandModeDirection))
            : NO;

        MGRegisterVolteRounded();
        NSLog(@"[GboardGrimoire] hooks: keyDef=%d keyContent=%d highlight=%d layers=%d keyboard=%d fragment=%d fixed=%d container=%d selectorPopup=%d selectorAttach=%d selectorData=%d selectorHighlight=%d candidateAnnotationText=%d slidePopup=%d bubblePopup=%d menu=%d menuConfig=%d menuItem=%d keyList=%d keyCollection=%d candidatesCollection=%d candidates=%d adaptableCandidate=%d basicPopup=%d flickPopup=%d",
              keyDef, keyContent, highlight, layers, keyboardLayout, fragmentLayout,
              fixedLayout, containerLayout, selectorPopupLayout, selectorPopupAttached,
              selectorItemKeyData, selectorItemHighlight, candidateAnnotationText, slidePopupLayout, bubblePopupLayout,
              menuLayout, menuConfiguration, menuItemLayout, softKeyListLayout,
              softKeyCollectionLayout, candidatesCollectionLayout, candidateLayout, adaptableCandidateLayout,
              basicPopupLayout, flickPopupLayout);
        NSLog(@"[GboardGrimoire] layout helper hooks: super=%d header=%d body=%d promo=%d holder=%d oneHand=%d close=%d orientation=%d full=%d type=%d direction=%d",
              layoutHelperSuperView, layoutHelperHeader, layoutHelperBody, layoutHelperPromo,
              layoutHelperHolder, layoutHelperOneHand, layoutHelperClose, layoutHelperOrientation,
              layoutHelperFull, layoutHelperType, layoutHelperDirection);
    }
}