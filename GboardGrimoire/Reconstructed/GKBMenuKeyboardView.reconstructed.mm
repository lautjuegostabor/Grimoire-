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
- (void)configureAsFirstColumn:(UIView *)container height:(CGFloat)height;
- (void)configureAsFirstColumn:(UIView *)container;
- (void)configureAsSecondColumn:(UIView *)container height:(CGFloat)height;
- (void)configureAsSelectedLanguageInFirstColumn:(UIView *)container;
- (void)configureAsSelectedLanguageInSecondColumn:(UIView *)container;
- (void)configureFirstSecondColumn:(UIView *)container;
- (void)configureLastSecondColumn:(UIView *)container;
+ (NSInteger)rowCountForLanguageCount:(NSInteger)languageCount
              shouldShowOneHandMode:(BOOL)showOneHandMode;
+ (BOOL)isTwoColumnLayout:(NSInteger)languageCount
   shouldShowOneHandMode:(BOOL)showOneHandMode;
- (void)configureForLanguageCount:(NSInteger)languageCount
           shouldShowOneHandMode:(BOOL)showOneHandMode
                            width:(CGFloat)width
                           height:(CGFloat)height;
@end

static void MGApplyMenuItemSelectorToSubviews(UIView *container,
                                               SEL selector,
                                               BOOL takesHeight,
                                               CGFloat height) {
    Class menuItemClass = NSClassFromString(@"GKBMenuItemSoftKeyView");
    for (UIView *subview in container.subviews) {
        if (!menuItemClass || ![subview isKindOfClass:menuItemClass] ||
            ![subview respondsToSelector:selector]) continue;
        if (takesHeight) {
            ((void (*)(id, SEL, CGFloat))objc_msgSend)(subview, selector, height);
        } else {
            ((void (*)(id, SEL))objc_msgSend)(subview, selector);
        }
    }
}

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

@implementation GKBMenuKeyboardView (ReconstructedMenuItemConfiguration)

- (void)configureAsFirstColumn:(UIView *)container height:(CGFloat)height {
    // IMP 0x100273a84 -> GKBMenuItemSoftKeyView.configureAsFirstColumnItemWithHeight:
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureAsFirstColumnItemWithHeight:"), YES, height);
}

- (void)configureAsFirstColumn:(UIView *)container {
    // IMP 0x100273c50 -> GKBMenuItemSoftKeyView.configureAsFirstColumnItem
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureAsFirstColumnItem"), NO, 0.0);
}

- (void)configureAsSecondColumn:(UIView *)container height:(CGFloat)height {
    // IMP 0x100273e0c -> GKBMenuItemSoftKeyView.configureAsSecondColumnItemWithHeight:
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureAsSecondColumnItemWithHeight:"), YES, height);
}

- (void)configureAsSelectedLanguageInFirstColumn:(UIView *)container {
    // IMP 0x100273fd8 -> GKBMenuItemSoftKeyView.configureFirstColumnCheckmarkTrailingConstraint
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureFirstColumnCheckmarkTrailingConstraint"), NO, 0.0);
}

- (void)configureAsSelectedLanguageInSecondColumn:(UIView *)container {
    // IMP 0x100274194 -> GKBMenuItemSoftKeyView.configureSecondColumnCheckmarkTrailingConstraint
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureSecondColumnCheckmarkTrailingConstraint"), NO, 0.0);
}

- (void)configureFirstSecondColumn:(UIView *)container {
    // IMP 0x100274350 -> GKBMenuItemSoftKeyView.configureFirstSecondColumnItem
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureFirstSecondColumnItem"), NO, 0.0);
}

- (void)configureLastSecondColumn:(UIView *)container {
    // IMP 0x10027450c -> GKBMenuItemSoftKeyView.configureLastSecondColumnItem
    MGApplyMenuItemSelectorToSubviews(container,
        NSSelectorFromString(@"configureLastSecondColumnItem"), NO, 0.0);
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


@implementation GKBMenuKeyboardView (ReconstructedLanguageCountLayout)

- (void)configureForLanguageCount:(NSInteger)languageCount
           shouldShowOneHandMode:(BOOL)showOneHandMode
                            width:(CGFloat)width
                           height:(CGFloat)height {
    // IMP 0x1002722ac. Rebuild the two menu columns from the active language
    // outlets, then constrain each item to a fixed column width and row height.
    NSArray<UIView *> *languages = self.languageViews;
    NSInteger activeLanguageCount = MAX(0, MIN(languageCount, (NSInteger)languages.count));
    BOOL twoColumns = [[self class] isTwoColumnLayout:languageCount
                                 shouldShowOneHandMode:showOneHandMode];
    NSInteger rowCount = [[self class] rowCountForLanguageCount:languageCount
                                          shouldShowOneHandMode:showOneHandMode];
    if (rowCount <= 0 || width <= 0.0 || height <= 0.0) {
        [self hideUnusedViews];
        return;
    }

    CGFloat columnWidth = twoColumns ? width * 0.5 : width;
    CGFloat rowHeight = height / (CGFloat)rowCount;

    NSMutableArray<UIView *> *firstColumn = [NSMutableArray array];
    NSMutableArray<UIView *> *secondColumn = [NSMutableArray array];
    if (self.settingsMenuView) [firstColumn addObject:self.settingsMenuView];

    if (twoColumns) {
        // The first column keeps the first two language choices beside Settings.
        NSInteger nextLanguageIndex = MIN(activeLanguageCount, 2);
        for (NSInteger index = 0; index < nextLanguageIndex; index++) {
            UIView *view = languages[(NSUInteger)index];
            if (view) [firstColumn addObject:view];
        }

        // With five or more languages in one-hand mode, the third language
        // joins the first column; the remaining languages flow to column two.
        if (showOneHandMode && activeLanguageCount >= 5) {
            UIView *thirdLanguage = languages[2];
            if (thirdLanguage) [firstColumn addObject:thirdLanguage];
            nextLanguageIndex = 3;
        }

        if (showOneHandMode && self.oneHandModeMenuView) {
            [firstColumn addObject:self.oneHandModeMenuView];
        }

        for (NSInteger index = nextLanguageIndex; index < activeLanguageCount; index++) {
            UIView *view = languages[(NSUInteger)index];
            if (view) [secondColumn addObject:view];
        }
        if (self.nextKeyboardMenuView) [secondColumn addObject:self.nextKeyboardMenuView];
    } else {
        if (showOneHandMode && self.oneHandModeMenuView) {
            [firstColumn addObject:self.oneHandModeMenuView];
        }
        for (NSInteger index = 0; index < activeLanguageCount; index++) {
            UIView *view = languages[(NSUInteger)index];
            if (view) [firstColumn addObject:view];
        }
        if (self.nextKeyboardMenuView) [firstColumn addObject:self.nextKeyboardMenuView];
    }

    // Gboard resets every outlet before rebuilding the active constraints.
    for (UIView *menuView in self.allViews) {
        [self resetMenuItem:menuView];
        menuView.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint deactivateConstraints:menuView.constraints];
    }
    [NSLayoutConstraint deactivateConstraints:self.constraints];

    NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray array];
    UIView *previous = nil;

    for (NSUInteger index = 0; index < firstColumn.count; index++) {
        UIView *menuView = firstColumn[index];
        [self configureAsFirstColumn:menuView height:rowHeight];
        [self configureAsFirstColumn:menuView];
        [self configureAsSelectedLanguageInFirstColumn:menuView];

        [constraints addObject:[menuView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor]];
        NSLayoutAnchor *topAnchor = previous ? previous.bottomAnchor : self.topAnchor;
        [constraints addObject:[menuView.topAnchor constraintEqualToAnchor:topAnchor]];
        [constraints addObject:[menuView.widthAnchor constraintEqualToConstant:columnWidth]];
        [constraints addObject:[menuView.heightAnchor constraintEqualToConstant:rowHeight]];
        previous = menuView;
    }

    previous = nil;
    for (NSUInteger index = 0; index < secondColumn.count; index++) {
        UIView *menuView = secondColumn[index];
        [self configureAsSecondColumn:menuView height:rowHeight];
        [self configureAsSelectedLanguageInSecondColumn:menuView];
        if (index == 0) [self configureFirstSecondColumn:menuView];
        if (index + 1 == secondColumn.count) [self configureLastSecondColumn:menuView];

        [constraints addObject:[menuView.leadingAnchor
            constraintEqualToAnchor:self.leadingAnchor constant:columnWidth]];
        [constraints addObject:[menuView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor]];
        NSLayoutAnchor *topAnchor = previous ? previous.bottomAnchor : self.topAnchor;
        [constraints addObject:[menuView.topAnchor constraintEqualToAnchor:topAnchor]];
        [constraints addObject:[menuView.heightAnchor constraintEqualToConstant:rowHeight]];
        previous = menuView;
    }

    [NSLayoutConstraint activateConstraints:constraints];
    [self hideUnusedViews];
}

@end
