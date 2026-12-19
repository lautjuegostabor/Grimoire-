// GKBSoftKeyboardViewWithFixedLayout — source reconstruction from the original ARM64.
// This is reconstructed analysis code, not Google's original source.

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

@class GKBKeyboardViewStyleDef;
@class GKBKeyboardViewFragmentDef;
@class GKBKeyboardViewFragmentDef;
@class GKBMetaDataFiles;
@class GKBSoftKeyboardFragmentView;

@interface NSBundle (GKBBundledData)
+ (NSData *)gkb_bundledDataForName:(NSString *)name;
@end


@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedLayoutLifecycle)

- (void)setLayoutName:(NSString *)layoutName {
    // IMP 0x100280154. Copy and strongly store the supplied layout name,
    // then remove all current fragment subviews. No new layout is built here.
    NSString *copiedName = [layoutName copy];
    objc_setProperty_nonatomic_copy(self, @selector(layoutName), copiedName, 0);
    for (UIView *subview in self.subviews) {
        [subview removeFromSuperview];
    }
}

- (void)setNeedsLayout {
    // IMP 0x100280758. Call super and propagate setNeedsLayout to subviews.
    [super setNeedsLayout];
    [self.subviews makeObjectsPerformSelector:@selector(setNeedsLayout)];
}

- (void)createKeyboard {
    // IMP 0x1002807d0.
    CGFloat bodyHeight = 0.0;
    id layoutName = self.layoutName;
    Class heightsClass = NSClassFromString(@"GKBKeyboardHeightsUtilities");
    SEL heightSelector = NSSelectorFromString(@"keyboardBodyHeightForLayout:");
    if ([heightsClass respondsToSelector:heightSelector]) {
        bodyHeight = ((CGFloat (*)(id, SEL, id))objc_msgSend)(heightsClass, heightSelector, layoutName);
    }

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

    NSMutableDictionary *styleIndex = [NSMutableDictionary dictionary];
    MGSetObjectIvar(self, "_stylesArray", styleIndex);
    GKBKeyboardViewStyleDef *styleDefinition = MGGetObjectIvar(self, "_styleDefinition");
    for (id style in styleDefinition.stylesArray) {
        NSString *styleName = MGSendObject(style, @selector(styleName));
        if (styleName.length > 0) styleIndex[styleName] = style;
    }

    NSArray *fragmentDefinitions = MGGetObjectIvar(self, "_fragments");
    for (GKBKeyboardViewFragmentDef *fragmentDefinition in fragmentDefinitions) {
        NSString *type = fragmentDefinition.type;
        GKBKeyboardViewFragmentDef *resolved = [self fragmentWithType:type];
        if (resolved) [self createFragmentView:resolved];
    }
}

@end

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedMetadataFileLookup)

+ (NSString *)fileNameForID:(NSString *)identifier inEntries:(GKBMetaDataFiles *)entries {
    if (identifier.length == 0 || !entries) return nil;
    // IMP 0x1002810f0: iterate nameEntriesArray, compare each entry.id_p
    // with the requested identifier using isEqualToString:, return fileName.
    for (id entry in entries.nameEntriesArray) {
        NSString *entryID = MGSendObject(entry, NSSelectorFromString(@"id_p"));
        if ([entryID isEqualToString:identifier]) {
            return MGSendObject(entry, @selector(fileName));
        }
    }
    return nil;
}

+ (NSString *)fragementFileNameForID:(NSString *)identifier {
    // IMP 0x100280f50. Cache parsed fragment_definitions.pb metadata.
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
    // IMP 0x100281020. Cache parsed style_definitions.pb metadata.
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

@interface GKBKeyboardViewStyleDef : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSArray *)stylesArray;
@end

@interface GKBKeyboardViewFragmentDef : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSString *)type;
@end

@interface GKBMetaDataFiles : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
- (NSArray *)nameEntriesArray;
@end

@interface UIView (GKBThemeTag)
@property (nonatomic, copy) NSString *themeTag;
@end

@interface GKBSoftKeyboardFragmentView : UIView
- (instancetype)initWithStyleDefination:(id)styleDefinition
                     fragmentDefination:(id)fragmentDefinition
                                 styles:(NSDictionary *)styles;
@end

@interface GKBSoftKeyboardViewWithFixedLayout : UIView
+ (NSString *)fragementFileNameForID:(NSString *)identifier;
+ (NSString *)styleFileNameForID:(NSString *)identifier;
+ (NSString *)fileNameForID:(NSString *)identifier inEntries:(GKBMetaDataFiles *)entries;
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
    if (ivar) object_setIvar(object, ivar, value);
}

@implementation GKBSoftKeyboardViewWithFixedLayout (ReconstructedDefinitionLoading)

- (CGFloat)resolveSize:(CGFloat)value basedOn:(CGFloat)basis {
    // IMP 0x100280d98. fmul(value,basis), compare value to 1.0,
    // select value when value > 1.0; otherwise select value*basis.
    return value > 1.0 ? value : value * basis;
}

- (GKBKeyboardViewStyleDef *)styleWithName:(NSString *)name {
    // IMP 0x100280b58.
    // A leading ':' is stripped before looking up the resource file identifier.
    NSString *identifier = [name hasPrefix:@":"]
        ? [name substringFromIndex:1]
        : name;

    NSString *fileBaseName = [[self class] styleFileNameForID:identifier];
    if (fileBaseName.length == 0) return nil;

    NSString *resourceName = [NSString stringWithFormat:@"%@.pb", fileBaseName];
    NSData *data = [NSBundle gkb_bundledDataForName:resourceName];
    if (!data) return nil;

    return [GKBKeyboardViewStyleDef parseFromData:data error:nil];
}

- (GKBKeyboardViewFragmentDef *)fragmentWithType:(NSString *)type {
    // IMP 0x100280cac. nil input returns nil.
    if (!type) return nil;

    NSString *fileBaseName = [[self class] fragementFileNameForID:type];
    if (fileBaseName.length == 0) return nil;

    NSString *resourceName = [NSString stringWithFormat:@"%@.pb", fileBaseName];
    NSData *data = [NSBundle gkb_bundledDataForName:resourceName];
    if (!data) return nil;

    return [GKBKeyboardViewFragmentDef parseFromData:data error:nil];
}

- (void)createFragmentView:(GKBKeyboardViewFragmentDef *)fragment {
    // IMP 0x100280dac.
    // The original method creates a GKBSoftKeyboardFragmentView using the
    // instance's style definition and styles dictionary, sets its identifiers,
    // adds it to the view hierarchy, and registers it by restorationIdentifier.
    if (!fragment) return;

    id styleDefinition = MGGetObjectIvar(self, "_styleDefinition");
    NSDictionary *styles = MGGetObjectIvar(self, "_stylesArray");

    GKBSoftKeyboardFragmentView *fragmentView =
        [[GKBSoftKeyboardFragmentView alloc] initWithStyleDefination:styleDefinition
                                                 fragmentDefination:fragment
                                                             styles:styles];
    if (!fragmentView) return;

    NSString *type = fragment.type;
    fragmentView.restorationIdentifier = type;
    fragmentView.translatesAutoresizingMaskIntoConstraints = NO;
    fragmentView.themeTag = fragmentView.restorationIdentifier;
    fragmentView.autoresizingMask = UIViewAutoresizingNone;
    [self addSubview:fragmentView];

    NSMutableDictionary *viewsByIdentifier = MGGetObjectIvar(self, "_allFragmentViews");
    if (!viewsByIdentifier) {
        viewsByIdentifier = [NSMutableDictionary dictionary];
        MGSetObjectIvar(self, "_allFragmentViews", viewsByIdentifier);
    }

    NSString *restorationIdentifier = fragmentView.restorationIdentifier;
    if (restorationIdentifier.length > 0) {
        viewsByIdentifier[restorationIdentifier] = fragmentView;
    }
}

@end
