// GKBSoftKeyboardViewWithFixedLayout — partial source reconstruction from original ARM64.
// NOT Google's original source. In this file, layoutSubviews is a geometry
// scaffold only: the binary performs additional frame/constraint updates that
// are not yet mapped. Do not treat this method as a replacement implementation.

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSBundle (GKBBundledData)
+ (NSData *)gkb_bundledDataForName:(NSString *)name;
@end

@interface UIView (GKBThemeTag)
- (void)setThemeTag:(id)tag;
@end

@interface GKBMetaDataFiles : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSArray *)nameEntriesArray;
@end

@interface GKBKeyboardViewPaddingDef : NSObject
- (float)leftValue;
- (float)rightValue;
- (float)topValue;
- (float)bottomValue;
@end

@interface GKBKeyboardViewFragmentFrameDef : NSObject
- (float)left;
- (float)top;
- (float)width;
- (float)height;
@end

@interface GKBKeyboardViewStyleDef : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSArray *)stylesArray;
- (NSArray *)fragmentsArray;
- (GKBKeyboardViewPaddingDef *)keyboardPadding;
@end

@interface GKBKeyboardViewFragmentDef : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSString *)type;
@end

@interface GKBSoftKeyboardFragmentView : UIView
- (instancetype)initWithStyleDefination:(id)styleDefinition
                    fragmentDefination:(id)fragmentDefinition
                                 styles:(NSDictionary *)styles;
@end

@interface GKBKeyboardHeightsUtilities : NSObject
+ (CGFloat)keyboardBodyHeightForLayout:(NSString *)layoutName;
@end

@interface GKBSoftKeyboardViewWithFixedLayout : UIView
@property (nonatomic, copy) NSString *layoutName;
- (void)setLayoutName:(NSString *)layoutName;
- (void)layoutSubviews;
- (void)setNeedsLayout;
- (void)createKeyboard;
- (GKBKeyboardViewStyleDef *)styleWithName:(NSString *)name;
- (GKBKeyboardViewFragmentDef *)fragmentWithType:(NSString *)type;
- (CGFloat)resolveSize:(CGFloat)value basedOn:(CGFloat)basis;
- (void)createFragmentView:(GKBKeyboardViewFragmentDef *)fragment;
+ (NSString *)fragementFileNameForID:(NSString *)identifier;
+ (NSString *)styleFileNameForID:(NSString *)identifier;
+ (NSString *)fileNameForID:(NSString *)identifier inEntries:(GKBMetaDataFiles *)entries;
@end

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

static id MGSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static float MGSendFloat(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return 0.0f;
    return ((float (*)(id, SEL))objc_msgSend)(object, selector);
}


@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedFragmentGeometry)

- (void)layoutSubviews {
    // IMP 0x100280308 — PARTIAL ONLY.
    // Confirmed: keyboardPadding and fragment frame fields are read, available
    // dimensions are computed, CGRectIntegral/CGRectEqualToRect are used.
    // Additional setFrame:/constraint work exists in the ARM64 body and is not
    // represented completely below. Preserve the original Gboard method in use.
    [super layoutSubviews];
    if (self.hidden) return;

    CGRect bounds = self.bounds;
    id styleDefinition = MGGetObjectIvar(self, "_styleDefinition");
    GKBKeyboardViewPaddingDef *keyboardPadding =
        MGSendObject(styleDefinition, @selector(keyboardPadding));

    CGFloat leftPadding = MGSendFloat(keyboardPadding, @selector(leftValue));
    CGFloat rightPadding = MGSendFloat(keyboardPadding, @selector(rightValue));
    CGFloat topPadding = MGSendFloat(keyboardPadding, @selector(topValue));
    CGFloat bottomPadding = MGSendFloat(keyboardPadding, @selector(bottomValue));

    CGFloat availableWidth = CGRectGetWidth(bounds) - leftPadding - rightPadding;
    CGFloat availableHeight = CGRectGetHeight(bounds) - topPadding - bottomPadding;

    NSArray *fragments = MGGetObjectIvar(self, "_fragments");
    NSDictionary *fragmentViews = MGGetObjectIvar(self, "_allFragmentViews");

    for (id fragmentDefinition in fragments) {
        NSString *type = MGSendObject(fragmentDefinition, @selector(type));
        UIView *fragmentView = type ? fragmentViews[type] : nil;
        GKBKeyboardViewFragmentFrameDef *frameDefinition =
            MGSendObject(fragmentDefinition, @selector(frame));

        CGFloat left = leftPadding +
            [self resolveSize:MGSendFloat(frameDefinition, @selector(left))
                    basedOn:availableWidth];
        CGFloat top = topPadding +
            [self resolveSize:MGSendFloat(frameDefinition, @selector(top))
                    basedOn:availableHeight];
        CGFloat width =
            [self resolveSize:MGSendFloat(frameDefinition, @selector(width))
                    basedOn:availableWidth];
        CGFloat height =
            [self resolveSize:MGSendFloat(frameDefinition, @selector(height))
                    basedOn:availableHeight];

        CGRect targetFrame = CGRectIntegral(CGRectMake(left, top, width, height));
        if (!CGRectEqualToRect(fragmentView.frame, targetFrame)) {
            fragmentView.frame = targetFrame;
        }
    }
}

@end

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedLayoutNameAccessor)

- (NSString *)layoutName {
    // IMP 0x100281298 — direct strong ivar getter.
    Ivar ivar = class_getInstanceVariable([self class], "_layoutName");
    return ivar ? object_getIvar(self, ivar) : nil;
}

@end

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedLayoutLifecycle)

- (void)setLayoutName:(NSString *)layoutName {
    // IMP 0x100280154.
    // Copy and store the new layout identifier, then remove existing subviews.
    NSString *copiedName = [layoutName copy];
    Ivar ivar = class_getInstanceVariable([self class], "_layoutName");
    if (ivar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
        objc_storeStrong(storage, copiedName);
    }

    NSArray<UIView *> *existingSubviews = [self.subviews copy];
    for (UIView *subview in existingSubviews) {
        [subview removeFromSuperview];
    }
}

- (void)setNeedsLayout {
    // IMP 0x100280758. Call super, then propagate setNeedsLayout to subviews.
    [super setNeedsLayout];
    [self.subviews makeObjectsPerformSelector:@selector(setNeedsLayout)];
}

- (void)createKeyboard {
    // IMP 0x1002807d0.
    CGFloat bodyHeight = [GKBKeyboardHeightsUtilities keyboardBodyHeightForLayout:self.layoutName];

    self.translatesAutoresizingMaskIntoConstraints = NO;
    NSLayoutConstraint *heightConstraint =
        [NSLayoutConstraint constraintWithItem:self
                                     attribute:NSLayoutAttributeHeight
                                     relatedBy:NSLayoutRelationEqual
                                        toItem:nil
                                     attribute:NSLayoutAttributeNotAnAttribute
                                    multiplier:1.0
                                      constant:bodyHeight];
    [self addConstraint:heightConstraint];

    GKBKeyboardViewStyleDef *styleDefinition = MGGetObjectIvar(self, "_styleDefinition");
    NSMutableDictionary *stylesByName = [NSMutableDictionary dictionary];
    MGSetObjectIvar(self, "_stylesArray", stylesByName);

    for (id style in styleDefinition.stylesArray) {
        NSString *styleName = MGSendObject(style, @selector(styleName));
        if (styleName.length > 0) {
            stylesByName[styleName] = style;
        }
    }

    NSArray *fragmentDefinitions = styleDefinition.fragmentsArray;
    MGSetObjectIvar(self, "_fragments", fragmentDefinitions);
    for (GKBKeyboardViewFragmentDef *fragmentDefinition in fragmentDefinitions) {
        NSString *type = fragmentDefinition.type;
        GKBKeyboardViewFragmentDef *resolvedFragment = [self fragmentWithType:type];
        if (resolvedFragment) {
            [self createFragmentView:resolvedFragment];
        }
    }
}

@end

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedDefinitionLoading)

- (CGFloat)resolveSize:(CGFloat)value basedOn:(CGFloat)basis {
    // IMP 0x100280d98: fmul(value,basis), compare value to 1.0,
    // select value when value > 1.0; otherwise select value*basis.
    return value > 1.0 ? value : value * basis;
}

- (GKBKeyboardViewStyleDef *)styleWithName:(NSString *)name {
    // IMP 0x100280b58. A leading ':' is stripped before file-name lookup.
    NSString *identifier = [name hasPrefix:@":"]
        ? [name substringFromIndex:1]
        : name;

    NSString *baseName = [[self class] styleFileNameForID:identifier];
    if (baseName.length == 0) return nil;

    NSData *data = [NSBundle gkb_bundledDataForName:[baseName stringByAppendingString:@".pb"]];
    if (!data) return nil;
    return [GKBKeyboardViewStyleDef parseFromData:data error:nil];
}

- (GKBKeyboardViewFragmentDef *)fragmentWithType:(NSString *)type {
    // IMP 0x100280cac.
    if (!type) return nil;

    NSString *baseName = [[self class] fragementFileNameForID:type];
    if (baseName.length == 0) return nil;

    NSData *data = [NSBundle gkb_bundledDataForName:[baseName stringByAppendingString:@".pb"]];
    if (!data) return nil;
    return [GKBKeyboardViewFragmentDef parseFromData:data error:nil];
}

- (void)createFragmentView:(GKBKeyboardViewFragmentDef *)fragment {
    // IMP 0x100280dac. Create the fragment view, set its identifiers,
    // attach it, and register it under restorationIdentifier in _allFragmentViews.
    if (!fragment) return;

    id styleDefinition = MGGetObjectIvar(self, "_styleDefinition");
    NSDictionary *styles = MGGetObjectIvar(self, "_stylesArray");
    GKBSoftKeyboardFragmentView *fragmentView =
        [[GKBSoftKeyboardFragmentView alloc] initWithStyleDefination:styleDefinition
                                                 fragmentDefination:fragment
                                                             styles:styles];
    if (!fragmentView) return;

    fragmentView.restorationIdentifier = fragment.type;
    fragmentView.translatesAutoresizingMaskIntoConstraints = NO;
    [fragmentView setThemeTag:fragmentView.restorationIdentifier];
    fragmentView.autoresizingMask = UIViewAutoresizingNone;
    [self addSubview:fragmentView];

    NSMutableDictionary *viewIndex = MGGetObjectIvar(self, "_allFragmentViews");
    if (!viewIndex) {
        viewIndex = [NSMutableDictionary dictionary];
        MGSetObjectIvar(self, "_allFragmentViews", viewIndex);
    }

    NSString *identifier = fragmentView.restorationIdentifier;
    if (identifier.length > 0) {
        viewIndex[identifier] = fragmentView;
    }
}

@end

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedMetadataFileLookup)

+ (NSString *)fileNameForID:(NSString *)identifier inEntries:(GKBMetaDataFiles *)entries {
    // IMP 0x1002810f0: for each name entry compare entry.id_p with identifier;
    // on equality return entry.fileName, otherwise nil.
    if (identifier.length == 0 || !entries) return nil;
    for (id entry in entries.nameEntriesArray) {
        NSString *entryID = MGSendObject(entry, NSSelectorFromString(@"id_p"));
        if ([entryID isEqualToString:identifier]) {
            return MGSendObject(entry, @selector(fileName));
        }
    }
    return nil;
}

+ (NSString *)fragementFileNameForID:(NSString *)identifier {
    // IMP 0x100280f50: load fragment_definitions.pb once and cache metadata.
    if (identifier.length == 0) return nil;
    static GKBMetaDataFiles *entries = nil;
    @synchronized(self) {
        if (!entries) {
            NSData *data = [NSBundle gkb_bundledDataForName:@"fragment_definitions.pb"];
            if (data) entries = [GKBMetaDataFiles parseFromData:data error:nil];
        }
    }
    return [self fileNameForID:identifier inEntries:entries];
}

+ (NSString *)styleFileNameForID:(NSString *)identifier {
    // IMP 0x100281020: load style_definitions.pb once and cache metadata.
    if (identifier.length == 0) return nil;
    static GKBMetaDataFiles *entries = nil;
    @synchronized(self) {
        if (!entries) {
            NSData *data = [NSBundle gkb_bundledDataForName:@"style_definitions.pb"];
            if (data) entries = [GKBMetaDataFiles parseFromData:data error:nil];
        }
    }
    return [self fileNameForID:identifier inEntries:entries];
}

@end
