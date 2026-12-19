// GKBSoftKeyboardFragmentView — source-level reconstruction from the supplied
// Keyboard.ipa ARM64 disassembly and Objective-C runtime metadata.
// This is NOT Google's original source and is deliberately explicit about the
// portions whose geometry semantics still need instruction-level validation.

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <math.h>

@interface GKBSoftKeyboardFragmentView : UIView
- (instancetype)initWithStyleDefination:(id)styleDefinition
                    fragmentDefination:(id)fragmentDefinition
                                 styles:(NSMutableDictionary *)styles;
- (void)createKeys;
- (NSDictionary *)allSoftKeys;
- (void)createOneSoftKeyView:(id)keyDefinition style:(id)style className:(NSString *)className;
- (double)resolveSize:(double)value basedOn:(double)basis;
- (CGRect)roundedRect:(CGRect)rect;
@end

static id MGSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static NSInteger MGSendInteger(id object, SEL selector, NSInteger fallback) {
    if (!object || ![object respondsToSelector:selector]) return fallback;
    return ((NSInteger (*)(id, SEL))objc_msgSend)(object, selector);
}

static float MGSendFloat(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return 0.0f;
    return ((float (*)(id, SEL))objc_msgSend)(object, selector);
}

static BOOL MGSendBool(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(object, selector);
}

static CGFloat MGSendCGFloat(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return 0.0;
    return ((CGFloat (*)(id, SEL))objc_msgSend)(object, selector);
}

static void MGSendCGFloatSetter(id object, SEL selector, CGFloat value) {
    if (!object || ![object respondsToSelector:selector]) return;
    ((void (*)(id, SEL, CGFloat))objc_msgSend)(object, selector, value);
}

static id MGGetObjectIvar(id object, const char *name) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    return ivar ? object_getIvar(object, ivar) : nil;
}

static void MGSetObjectIvar(id object, const char *name, id value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) {
        NSLog(@"[GKB reconstruction] missing ivar %s on %@", name, NSStringFromClass([object class]));
        return;
    }
    id *storage = (id *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

@implementation GKBSoftKeyboardFragmentView (Reconstructed)

- (instancetype)initWithStyleDefination:(id)styleDefinition
                    fragmentDefination:(id)fragmentDefinition
                                 styles:(NSMutableDictionary *)styles {
    // IMP 0x10027e3b8: superclass init, strong-store the three supplied
    // objects, then invoke createKeys.
    self = [super init];
    if (!self) return nil;

    MGSetObjectIvar(self, "_styleDefinition", styleDefinition);
    MGSetObjectIvar(self, "_keyboardDefinition", fragmentDefinition);
    MGSetObjectIvar(self, "_styles", styles);
    [self createKeys];
    return self;
}

- (void)createKeys {
    // IMP 0x10027ec34: nested fast-enumeration loops over linesArray and
    // each line's keysArray. styleName selects a style from _styles; viewClass
    // is read from the key definition and passed to createOneSoftKeyView.
    id fragment = MGGetObjectIvar(self, "_keyboardDefinition");
    NSMutableDictionary *styles = MGGetObjectIvar(self, "_styles");
    if (!fragment || !styles) return;
    NSArray *lines = MGSendObject(fragment, @selector(linesArray));

    for (id line in lines) {
        NSArray *keys = MGSendObject(line, @selector(keysArray));
        for (id keyDefinition in keys) {
            NSString *styleName = MGSendObject(keyDefinition, @selector(styleName));
            id style = styleName ? styles[styleName] : nil;
            NSString *viewClassName = MGSendObject(keyDefinition, @selector(viewClass));
            [self createOneSoftKeyView:keyDefinition style:style className:viewClassName];
        }
    }
}

- (void)createOneSoftKeyView:(id)keyDefinition style:(id)style className:(NSString *)className {
    // IMP 0x10027eed8. Exact method contract is void (runtime type v40@0:8@16@24@32).
    // The stub type comes from the style; only stubType == 0 creates a view.
    if (MGSendInteger(style, @selector(stubType), -1) != 0) return;

    Class viewClass = NSClassFromString(className);
    UIView *keyView = [[viewClass alloc] init];
    keyView.hidden = YES;

    // keyPos is already the exact restoration identifier object in Gboard's
    // protobuf definition. The binary forwards it without string conversion.
    id keyPosition = MGSendObject(keyDefinition, @selector(keyPos));
    keyView.restorationIdentifier = keyPosition;

    SEL setThemeTag = NSSelectorFromString(@"setThemeTag:");
    if ([keyView respondsToSelector:setThemeTag]) {
        id themeTag = keyView.restorationIdentifier;
        ((void (*)(id, SEL, id))objc_msgSend)(keyView, setThemeTag, themeTag);
    }
    keyView.translatesAutoresizingMaskIntoConstraints = NO;
    keyView.autoresizingMask = UIViewAutoresizingNone;
    [self addSubview:keyView];
}

- (double)resolveSize:(double)value basedOn:(double)basis {
    // Exact arithmetic from IMP 0x10027f024.
    return value > 1.0 ? value : value * basis;
}

- (CGRect)roundedRect:(CGRect)rect {
    // Exact operation shape from IMP 0x10027f038: round each edge separately.
    CGFloat minX = round(CGRectGetMinX(rect));
    CGFloat minY = round(CGRectGetMinY(rect));
    CGFloat maxX = round(CGRectGetMaxX(rect));
    CGFloat maxY = round(CGRectGetMaxY(rect));
    return CGRectMake(minX, minY, maxX - minX, maxY - minY);
}


- (void)layoutSubviews {
    // IMP 0x10027e4b0. Reconstructed from the complete ARM64 instruction range.
    [super layoutSubviews];
    if (self.hidden) return;

    CGRect bounds = self.bounds;
    CGFloat keyboardWidth = CGRectGetWidth(bounds);
    CGFloat keyboardHeight = CGRectGetHeight(bounds);

    id fragmentDefinition = MGGetObjectIvar(self, "_keyboardDefinition");
    NSDictionary *styles = MGGetObjectIvar(self, "_styles");
    NSArray *lines = MGSendObject(fragmentDefinition, @selector(linesArray));
    NSDictionary *allSoftKeys = MGSendObject(self, @selector(allSoftKeys));

    CGFloat lineOriginY = 0.0;

    for (id line in lines) {
        NSArray *keys = MGSendObject(line, @selector(keysArray));
        CGFloat lineOriginX = 0.0;
        CGFloat lineHeight = 0.0;

        id previousStyle = nil;
        UIView *previousKeyView = nil;

        for (id keyDefinition in keys) {
            NSString *styleName = MGSendObject(keyDefinition, @selector(styleName));
            id style = styleName ? styles[styleName] : nil;
            NSInteger stubType = MGSendInteger(style, @selector(stubType), 0);

            // stubType 1 is a trailing spacer: grow the preceding key's host
            // frame and move its content by the same amount via paddingRight.
            if (stubType != 0) {
                CGFloat spacerWidth = [self resolveSize:
                    (double)MGSendFloat(style, @selector(widthValue))
                    basedOn:(double)keyboardWidth];

                if (stubType == 1 && previousKeyView) {
                    CGRect previousFrame = previousKeyView.frame;
                    previousFrame.size.width += spacerWidth;
                    previousKeyView.frame = previousFrame;

                    CGFloat previousRightPadding =
                        MGSendCGFloat(previousKeyView, @selector(paddingRight));
                    MGSendCGFloatSetter(previousKeyView,
                                        @selector(setPaddingRight:),
                                        previousRightPadding + spacerWidth);
                    // The binary advances the row cursor by the same spacer
                    // width after extending the preceding key's frame.
                    lineOriginX += spacerWidth;
                }

                previousStyle = style;
                continue;
            }

            id keyPosition = MGSendObject(keyDefinition, @selector(keyPos));
            UIView *keyView = keyPosition ? allSoftKeys[keyPosition] : nil;

            // A definition without a corresponding key view has no frame or
            // padding target. Preserve the row's previous style for spacer
            // semantics, but do not run geometry setters against nil.
            if (!keyView) {
                previousStyle = style;
                continue;
            }

            // The binary skips hidden key views before resolving their frame.
            if (keyView.hidden) {
                // ARM64 skips the hidden view but keeps the previous visible
                // key-view reference for a following stubType-1 spacer.
                previousStyle = style;
                continue;
            }

            // A preceding stubType 2 contributes a leading spacer to this key.
            CGFloat leadingStubWidth = 0.0;
            if (MGSendInteger(previousStyle, @selector(stubType), 0) == 2) {
                leadingStubWidth = [self resolveSize:
                    (double)MGSendFloat(previousStyle, @selector(widthValue))
                    basedOn:(double)keyboardWidth];
            }

            CGFloat keyWidth = [self resolveSize:
                (double)MGSendFloat(style, @selector(widthValue))
                basedOn:(double)keyboardWidth];
            CGFloat keyHeight = [self resolveSize:
                (double)MGSendFloat(style, @selector(heightValue))
                basedOn:(double)keyboardHeight];

            if (MGSendBool(style, @selector(affectLineHeight))) {
                lineHeight = keyHeight;
            }

            CGFloat keyOriginY = lineOriginY;
            if (keyOriginY + keyHeight > keyboardHeight) {
                keyOriginY = keyboardHeight - keyHeight;
            }

            CGRect targetFrame = [self roundedRect:CGRectMake(
                lineOriginX,
                keyOriginY,
                leadingStubWidth + keyWidth,
                keyHeight
            )];

            // Resolve nested hostViewPadding using key dimensions as the basis.
            id hostPadding = MGSendObject(style, @selector(hostViewPadding));
            CGFloat paddingLeft = leadingStubWidth + [self resolveSize:
                (double)MGSendFloat(hostPadding, @selector(leftValue))
                basedOn:(double)keyWidth];
            CGFloat paddingRight = [self resolveSize:
                (double)MGSendFloat(hostPadding, @selector(rightValue))
                basedOn:(double)keyWidth];
            CGFloat paddingTop = [self resolveSize:
                (double)MGSendFloat(hostPadding, @selector(topValue))
                basedOn:(double)keyHeight];
            CGFloat paddingBottom = [self resolveSize:
                (double)MGSendFloat(hostPadding, @selector(bottomValue))
                basedOn:(double)keyHeight];

            MGSendCGFloatSetter(keyView, @selector(setPaddingLeft:), paddingLeft);
            MGSendCGFloatSetter(keyView, @selector(setPaddingRight:), paddingRight);
            MGSendCGFloatSetter(keyView, @selector(setPaddingTop:), paddingTop);
            MGSendCGFloatSetter(keyView, @selector(setPaddingBottom:), paddingBottom);

            if (!CGRectEqualToRect(keyView.frame, targetFrame)) {
                keyView.frame = targetFrame;
            }

            lineOriginX += leadingStubWidth + keyWidth;
            previousKeyView = keyView;
            previousStyle = style;
        }

        lineOriginY += lineHeight;
    }
}

@end

