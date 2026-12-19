// GKBSoftKeyboardFragmentView — source-level reconstruction from the supplied
// Keyboard.ipa ARM64 disassembly and Objective-C runtime metadata.
// This is NOT Google's original source and is deliberately explicit about the
// portions whose geometry semantics still need instruction-level validation.

#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GKBSoftKeyboardFragmentView : UIView
- (instancetype)initWithStyleDefination:(id)styleDefinition
                    fragmentDefination:(id)fragmentDefinition
                                 styles:(NSMutableDictionary *)styles;
- (void)createKeys;
- (id)createOneSoftKeyView:(id)keyDefinition style:(id)style className:(NSString *)className;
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

- (id)createOneSoftKeyView:(id)keyDefinition style:(id)style className:(NSString *)className {
    // IMP 0x10027eed8: stubType is read from the style argument (not keyDef).
    // In the observed stubType==0 branch, Gboard resolves viewClassName,
    // alloc/init's a UIView subclass, initially hides it, copies keyPos into
    // restorationIdentifier and themeTag, disables autoresizing, then adds it.
    if (MGSendInteger(style, @selector(stubType), -1) != 0 || !className.length) return nil;

    Class viewClass = NSClassFromString(className);
    if (!viewClass || ![viewClass isSubclassOfClass:UIView.class]) return nil;
    UIView *keyView = [[viewClass alloc] init];
    if (!keyView) return nil;

    keyView.hidden = YES;
    id keyPosition = MGSendObject(keyDefinition, @selector(keyPos));
    NSString *identifier = [keyPosition isKindOfClass:NSString.class]
        ? keyPosition : [keyPosition respondsToSelector:@selector(stringValue)]
            ? [keyPosition stringValue] : [keyPosition description];
    keyView.restorationIdentifier = identifier;

    SEL setThemeTag = NSSelectorFromString(@"setThemeTag:");
    if ([keyView respondsToSelector:setThemeTag]) {
        ((void (*)(id, SEL, id))objc_msgSend)(keyView, setThemeTag, identifier);
    }
    keyView.translatesAutoresizingMaskIntoConstraints = NO;
    keyView.autoresizingMask = UIViewAutoresizingNone;
    [self addSubview:keyView];
    return keyView;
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

@end

/*
 layoutSubviews (IMP 0x10027e4b0) remains deliberately unimplemented here.
 Confirmed from ARM64:
 - super layoutSubviews, hidden early-return, bounds and linesArray/keysArray enumeration.
 - styles are resolved by styleName; key views are indexed by keyPos in allSoftKeys.
 - separate stubType paths exist. One resolves widthValue and advances horizontal
   layout; the stubType==0 path looks up the key view, checks isHidden, then
   calculates frame/padding.
 - heightValue and affectLineHeight feed row-height handling; hostViewPadding and
   the four padding setters are used.
 - roundedRect: and CGRectEqualToRect gate frame updates.
 The exact per-branch padding arguments and final key rectangles are not fully
 mapped yet, so no substitute implementation is added rather than guessing.
*/
