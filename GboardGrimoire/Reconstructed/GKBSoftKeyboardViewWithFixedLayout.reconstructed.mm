// GKBSoftKeyboardViewWithFixedLayout — source reconstruction from the original ARM64.
// This is reconstructed analysis code, not Google's original source.

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@class GKBKeyboardViewStyleDef;
@class GKBKeyboardViewFragmentDef;
@class GKBKeyboardViewFragmentDef;
@class GKBMetaDataFiles;
@class GKBSoftKeyboardFragmentView;

@interface NSBundle (GKBBundledData)
+ (NSData *)gkb_bundledDataForName:(NSString *)name;
@end

@interface GKBKeyboardViewStyleDef : NSObject
+ (instancetype)parseFromData:(NSData *)data error:(NSError **)error;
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
