// GKBMenuKeyboardView — partial source reconstruction from Keyboard.ipa ARM64.
// NOT Google's original source. Geometry/configuration methods remain owned by Gboard.
#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GKBMenuKeyboardView : UIView
@property (nonatomic, strong) UIView *settingsMenuView;
@property (nonatomic, strong) UIView *oneHandModeMenuView;
@property (nonatomic, strong) UIView *languageOneMenuView;
@property (nonatomic, strong) UIView *languageTwoMenuView;
@property (nonatomic, strong) UIView *languageThreeMenuView;
@property (nonatomic, strong) UIView *languageFourMenuView;
@property (nonatomic, strong) UIView *languageFiveMenuView;
@property (nonatomic, strong) UIView *languageSixMenuView;
@property (nonatomic, strong) UIView *nextKeyboardMenuView;
- (NSArray<UIView *> *)allViews;
- (NSArray<UIView *> *)languageViews;
- (void)hideUnusedViews;
- (void)resetMenuItem:(UIView *)menuItem;
+ (NSInteger)rowCountForLanguageCount:(NSInteger)languageCount
              shouldShowOneHandMode:(BOOL)showOneHandMode;
+ (BOOL)isTwoColumnLayout:(NSInteger)languageCount
   shouldShowOneHandMode:(BOOL)showOneHandMode;
@end

@implementation GKBMenuKeyboardView (ReconstructedViewCollections)

- (NSArray<UIView *> *)allViews {
    // IMP 0x100273548. Return the nine menu outlets in this exact order.
    return @[
        self.settingsMenuView,
        self.oneHandModeMenuView,
        self.languageOneMenuView,
        self.languageTwoMenuView,
        self.languageThreeMenuView,
        self.languageFourMenuView,
        self.languageFiveMenuView,
        self.languageSixMenuView,
        self.nextKeyboardMenuView
    ];
}

- (NSArray<UIView *> *)languageViews {
    // IMP 0x100273748. Return the six language-key outlets in order.
    return @[
        self.languageOneMenuView,
        self.languageTwoMenuView,
        self.languageThreeMenuView,
        self.languageFourMenuView,
        self.languageFiveMenuView,
        self.languageSixMenuView
    ];
}

@end

@implementation GKBMenuKeyboardView (ReconstructedUnusedMenuItems)

- (void)hideUnusedViews {
    // IMP 0x1002733e8.
    // The original iterates allViews. An outlet is hidden exactly when its
    // softKeyDef is nil; populated views remain visible.
    for (UIView *menuView in self.allViews) {
        id definition = nil;
        SEL definitionSelector = NSSelectorFromString(@"softKeyDef");
        if ([menuView respondsToSelector:definitionSelector]) {
            definition = ((id (*)(id, SEL))objc_msgSend)(menuView, definitionSelector);
        }
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            menuView, @selector(setHidden:), definition == nil
        );
    }
}

@end

@implementation GKBMenuKeyboardView (ReconstructedResetMenuItem)

- (void)resetMenuItem:(UIView *)menuItem {
    // IMP 0x1002738c8. ARM64 sequence:
    // retain argument -> obtain subviews -> enumerate direct children ->
    // isKindOfClass:[GKBMenuItemSoftKeyView class] -> send reset.
    Class menuItemClass = NSClassFromString(@"GKBMenuItemSoftKeyView");
    SEL resetSelector = NSSelectorFromString(@"reset");

    for (UIView *subview in menuItem.subviews) {
        if (menuItemClass && [subview isKindOfClass:menuItemClass] &&
            [subview respondsToSelector:resetSelector]) {
            ((void (*)(id, SEL))objc_msgSend)(subview, resetSelector);
        }
    }
}

@end

@implementation GKBMenuKeyboardView (ReconstructedMenuGridPolicy)

+ (NSInteger)rowCountForLanguageCount:(NSInteger)languageCount
              shouldShowOneHandMode:(BOOL)showOneHandMode {
    // IMP 0x100273388. Exact branch result from ARM64.
    if (showOneHandMode) {
        if (languageCount < 3) return languageCount + 3;
        return languageCount >= 5 ? 5 : 4;
    }
    return languageCount < 4 ? languageCount + 2 : 4;
}

+ (BOOL)isTwoColumnLayout:(NSInteger)languageCount
   shouldShowOneHandMode:(BOOL)showOneHandMode {
    // IMP 0x1002733c0.
    if (languageCount >= 3 && showOneHandMode) return YES;
    return languageCount > 3 && !showOneHandMode;
}

@end
