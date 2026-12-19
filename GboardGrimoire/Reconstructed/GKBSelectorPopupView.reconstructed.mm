// GKBSelectorPopupView — source-level reconstruction from Keyboard.ipa ARM64.
// NOT Google's original source. populateContent and resolveLayout remain
// incomplete; the other documented methods are reference reconstructions.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

extern NSString *_GKBLocalizedKeyboardString(NSString *input);

@interface NSBundle (GKBSelectorKeyboardBundle)
+ (NSBundle *)gkb_keyboardBundle;
@end

@interface GKBSelectorPopupView : UIView
- (id)initializeWithActionDef:(id)actionDef softKeyView:(UIView *)softKeyView touchPoint:(CGPoint)touchPoint;
- (void)resolveLayout;
- (UIView *)loadSelectorItemView;
- (void)populateContent;
- (void)didMoveToSuperview;
- (UIView *)selectItemByIndex:(NSUInteger)index;
- (id)handleTouch:(id)touch;
- (void)reset;
- (void)deselectCurrentItem;
- (void)layoutSubviews;
- (BOOL)acceptsTouchEvents;
- (CGSize)estimatedSize;
- (CGVector)offset;
- (CGFloat)offsetX;
- (NSInteger)nextViewIndex:(NSInteger)index;
- (NSUInteger)position;
- (CGFloat)contentHeight;
- (NSInteger)maxItemsPerRow;
- (NSString *)itemLayout;
- (void)setItemLayout:(NSString *)itemLayout;
@end

static id MGSelectorSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static NSInteger MGSelectorReadIntegerIvar(GKBSelectorPopupView *view,
                                               const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return 0;
    return *(NSInteger *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

static CGRect MGSelectorReadRectIvar(GKBSelectorPopupView *view,
                                     const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return CGRectZero;
    return *(CGRect *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

@implementation GKBSelectorPopupView (ReconstructedWindowAwareLayoutResolution)

- (void)resolveLayout {
    // IMP 0x1002a14ac.
    // Gboard chooses the first visible key-view column based on the anchor's
    // rect in window coordinates and a 12-point inset from each window edge.
    UIView *anchorView = MGSelectorReadObjectIvar(self, "_anchorView");
    UIWindow *window = anchorView.window;
    if (!anchorView || !window) {
        MGSelectorStoreIntegerIvar(self, "_firstKeyViewColomn", 0);
        return;
    }

    CGRect anchorBounds = MGSelectorReadRectIvar(self, "_anchorBounds");
    CGRect anchorRectInWindow = [anchorView convertRect:anchorBounds toView:window];
    CGRect windowBounds = window.bounds;

    Ivar estimatedSizeIvar =
        class_getInstanceVariable([self class], "_estimatedSize");
    CGSize estimatedSize = estimatedSizeIvar
        ? *(CGSize *)((uint8_t *)(__bridge void *)self +
                      ivar_getOffset(estimatedSizeIvar))
        : CGSizeZero;

    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    if (itemsPerRow <= 0 || estimatedSize.width <= 0.0) {
        MGSelectorStoreIntegerIvar(self, "_firstKeyViewColomn", 0);
        return;
    }

    const CGFloat edgeInset = 12.0;
    CGFloat rightLimit = CGRectGetMaxX(windowBounds) - edgeInset;
    CGFloat popupWidth = estimatedSize.width;
    CGFloat anchorMinX = CGRectGetMinX(anchorRectInWindow);
    CGFloat anchorMaxX = CGRectGetMaxX(anchorRectInWindow);

    NSInteger firstColumn = 0;

    // If the full popup width fits to the right of the anchor, leave the
    // first column at zero.
    if (anchorMinX + popupWidth >= rightLimit) {
        CGFloat leftLimit = CGRectGetMinX(windowBounds) + edgeInset;

        // Otherwise, if the full popup fits to the left, anchor its last
        // column to the touched key.
        if (anchorMaxX - popupWidth > leftLimit) {
            firstColumn = itemsPerRow - 1;
        } else {
            // Neither side fits. Calculate how many whole item widths are
            // available between the window's left inset and the anchor.
            CGFloat itemWidth = popupWidth / (CGFloat)itemsPerRow;
            if (itemWidth > 0.0) {
                CGFloat availableWidth = anchorMinX - leftLimit;
                float roundedAvailableWidth = ceilf((float)availableWidth);
                double candidate =
                    (double)roundedAvailableWidth / (double)itemWidth;
                candidate = fmax(candidate, 0.0);
                candidate = fmin(candidate, (double)(itemsPerRow - 1));
                firstColumn = (NSInteger)candidate; // ARM64 FCVTZS
            }
        }
    }

    MGSelectorStoreIntegerIvar(self, "_firstKeyViewColomn", firstColumn);
}

@end

@implementation GKBSelectorPopupView (ReconstructedHorizontalOffsetAndPaging)

- (CGFloat)offsetX {
    // IMP 0x1002a1468. ARM64 loads _firstKeyViewColomn, _anchorBounds.origin.x
    // and _itemsPerRow, then computes -(firstColumn * anchorMinX / itemsPerRow).
    NSInteger firstColumn = MGSelectorReadIntegerIvar(self, "_firstKeyViewColomn");
    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    Ivar sizeIvar = class_getInstanceVariable([self class], "_estimatedSize");
    CGSize estimatedSize = sizeIvar
        ? *(CGSize *)((uint8_t *)(__bridge void *)self + ivar_getOffset(sizeIvar))
        : CGSizeZero;
    if (itemsPerRow == 0) return 0.0;
    CGFloat itemWidth = estimatedSize.width / (CGFloat)itemsPerRow;
    return -(CGFloat)firstColumn * itemWidth;
}

- (NSInteger)nextViewIndex:(NSInteger)index {
    // IMP 0x1002a16a4. Reproduce signed division/remainder and the two
    // edge-correction paths from the ARM64 sequence.
    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    NSInteger firstColumn = MGSelectorReadIntegerIvar(self, "_firstKeyViewColomn");
    if (itemsPerRow == 0) return 0;

    NSInteger page = index / itemsPerRow;
    NSInteger column = index - page * itemsPerRow;

    NSInteger mappedColumn = (column <= firstColumn)
        ? (2 * firstColumn - column + 1)
        : (2 * firstColumn - column);

    if (mappedColumn < 0) {
        mappedColumn = column + 1;
        if (mappedColumn < 0 || mappedColumn >= itemsPerRow) {
            page -= 1;
            mappedColumn = firstColumn;
        }
    } else if (mappedColumn >= itemsPerRow) {
        mappedColumn = column - 1;
        if (mappedColumn < 0 || mappedColumn >= itemsPerRow) {
            page -= 1;
            mappedColumn = firstColumn;
        }
    }

    return page * itemsPerRow + mappedColumn;
}

@end

static void MGSelectorStoreObjectIvar(GKBSelectorPopupView *view,
                                       const char *name,
                                       id value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

static id MGSelectorReadObjectIvar(GKBSelectorPopupView *view, const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    return ivar ? object_getIvar(view, ivar) : nil;
}

static void MGSelectorStoreNibIvar(GKBSelectorPopupView *view, UINib *nib) {
    MGSelectorStoreObjectIvar(view, "_popupLayoutNib", nib);
}

static void MGSelectorStorePointIvar(GKBSelectorPopupView *view,
                                     const char *name,
                                     CGPoint value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    *(CGPoint *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar)) = value;
}

static void MGSelectorStoreRectIvar(GKBSelectorPopupView *view,
                                    const char *name,
                                    CGRect value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    *(CGRect *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar)) = value;
}

static void MGSelectorStoreSizeIvar(GKBSelectorPopupView *view,
                                    const char *name,
                                    CGSize value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    *(CGSize *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar)) = value;
}

static void MGSelectorStoreIntegerIvar(GKBSelectorPopupView *view,
                                       const char *name,
                                       NSInteger value) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return;
    *(NSInteger *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar)) = value;
}

@implementation GKBSelectorPopupView (ReconstructedCellLayout)

- (void)layoutSubviews {
    // IMP 0x1002a0dfc. Once key data exists, divide the estimated popup width
    // by itemsPerRow and place each direct subview in row-major order.
    [super layoutSubviews];
    if (MGSelectorReadIntegerIvar(self, "_itemCount") == 0) return;

    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    if (itemsPerRow <= 0) return;

    CGSize estimatedSize = self.estimatedSize;
    CGFloat itemWidth = estimatedSize.width / (CGFloat)itemsPerRow;
    CGFloat itemHeight = self.contentHeight;

    NSArray<UIView *> *itemViews = self.subviews;
    NSUInteger index = 0;
    for (UIView *itemView in itemViews) {
        NSInteger row = (NSInteger)(index / (NSUInteger)itemsPerRow);
        NSInteger column = (NSInteger)(index % (NSUInteger)itemsPerRow);

        CGRect frame = CGRectMake((CGFloat)column * itemWidth,
                                  (CGFloat)row * itemHeight,
                                  itemWidth,
                                  itemHeight);
        itemView.frame = frame;
        [itemView setNeedsDisplay];
        index++;
    }
}

@end

static double MGSelectorReadDoubleIvar(GKBSelectorPopupView *view,
                                           const char *name) {
    Ivar ivar = class_getInstanceVariable([view class], name);
    if (!ivar) return 0.0;
    return *(double *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
}

static void MGSelectorStoreObjectValue(GKBSelectorPopupView *view,
                                       const char *name,
                                       id value) {
    MGSelectorStoreObjectIvar(view, name, value);
}

@implementation GKBSelectorPopupView (ReconstructedTouchAndSelection)

- (id)handleTouch:(UITouch *)touch {
    // IMP 0x1002a0ff0.
    // Reject touches outside the anchor's expanded (2x width / 2x height)
    // hit region. When accepted, transform the point into the popup window,
    // clamp it to the popup frame minus one point, then map row/column using
    // ARM64 FCVTZU (unsigned conversion rounded toward zero).
    NSInteger itemCount = MGSelectorReadIntegerIvar(self, "_itemCount");
    if (itemCount == 0) {
        [self deselectCurrentItem];
        return nil;
    }

    CGPoint windowPoint = [touch locationInView:nil];
    CGRect anchorBounds = MGSelectorReadRectIvar(self, "_anchorBounds");
    double dx = fabs((double)windowPoint.x - CGRectGetMinX(anchorBounds));
    double dy = fabs((double)windowPoint.y - CGRectGetMinY(anchorBounds));

    // The comparison uses this popup's bounds.size (d9/d8 in ARM64),
    // not the anchor's contentBounds dimensions.
    if (dx > CGRectGetWidth(self.bounds) * 2.0 ||
        dy > CGRectGetHeight(self.bounds) * 2.0) {
        [self deselectCurrentItem];
        return nil;
    }

    UIView *superview = self.superview;
    CGPoint popupOriginInWindow = [superview convertPoint:self.frame.origin toView:nil];

    CGFloat localX = MIN(CGRectGetWidth(self.bounds) - 1.0,
                         windowPoint.x - popupOriginInWindow.x);
    CGFloat localY = MIN(CGRectGetHeight(self.bounds) - 1.0,
                         windowPoint.y - popupOriginInWindow.y);
    localX = MAX(localX, 0.0);
    localY = MAX(localY, 0.0);

    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    NSInteger numberOfRows = MGSelectorReadIntegerIvar(self, "_numberOfRows");
    if (itemsPerRow <= 0 || numberOfRows <= 0) {
        [self deselectCurrentItem];
        return nil;
    }

    double itemWidth = CGRectGetWidth(self.bounds) / (double)itemsPerRow;
    double itemHeight = CGRectGetHeight(self.bounds) / (double)numberOfRows;
    if (itemWidth <= 0.0 || itemHeight <= 0.0) {
        [self deselectCurrentItem];
        return nil;
    }

    NSUInteger row = (NSUInteger)(localY / itemHeight);
    NSUInteger column = (NSUInteger)(localX / itemWidth);
    NSUInteger index = row * (NSUInteger)itemsPerRow + column;

    UIView *selectedItem = [self selectItemByIndex:index];
    return MGSelectorSendObject(selectedItem, NSSelectorFromString(@"keyData"));
}

- (UIView *)selectItemByIndex:(NSUInteger)index {
    // IMP 0x1002a11e4. Fetch subviews[index] when in range, otherwise nil.
    // If the selection changes, fire haptics, unhighlight the previous item,
    // store/highlight the new item and announce its localized accessibility
    // label. Re-selecting the same view has no side effects.
    NSArray<UIView *> *items = self.subviews;
    UIView *newSelection = index < items.count ? items[index] : nil;

    UIView *oldSelection = MGSelectorReadObjectIvar(self, "_selectedItem");
    if (oldSelection == newSelection) return oldSelection;

    Class hapticClass = NSClassFromString(@"GKBHapticFeedbackManager");
    id hapticManager = MGSelectorSendObject(hapticClass, @selector(sharedInstance));
    SEL selectionChanged = NSSelectorFromString(@"selectionChanged");
    if ([hapticManager respondsToSelector:selectionChanged]) {
        ((void (*)(id, SEL))objc_msgSend)(hapticManager, selectionChanged);
    }

    if ([oldSelection respondsToSelector:@selector(setHighlighted:)]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            oldSelection, @selector(setHighlighted:), NO
        );
    }

    MGSelectorStoreObjectValue(self, "_selectedItem", newSelection);

    if ([newSelection respondsToSelector:@selector(setHighlighted:)]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            newSelection, @selector(setHighlighted:), YES
        );
    }

    NSString *label = MGSelectorSendObject(newSelection, @selector(accessibilityLabel));
    NSString *localizedLabel = label ? _GKBLocalizedKeyboardString(label) : nil;
    if (localizedLabel) {
        UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification,
                                        localizedLabel);
    }
    return newSelection;
}

@end

@implementation GKBSelectorPopupView (ReconstructedSelectionReset)

- (void)deselectCurrentItem {
    // IMP 0x1002a1384. Remove highlight from the selected item and clear ivar.
    id selectedItem = MGSelectorReadObjectIvar(self, "_selectedItem");
    if ([selectedItem respondsToSelector:@selector(setHighlighted:)]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(
            selectedItem, @selector(setHighlighted:), NO
        );
    }
    MGSelectorStoreObjectIvar(self, "_selectedItem", nil);
}

- (void)reset {
    // IMP 0x1002a13c4. Deselect, clear item count and remove all popup items.
    [self deselectCurrentItem];
    MGSelectorStoreIntegerIvar(self, "_itemCount", 0);
    [[self.subviews copy] makeObjectsPerformSelector:@selector(removeFromSuperview)];
}

@end

@implementation GKBSelectorPopupView (ReconstructedContentPopulation)

- (void)populateContent {
    // IMP 0x1002a08a4.
    // First create numberOfRows * itemsPerRow selector-item views. Then bind
    // each subview to the matching key-data, optional popup label and popup
    // icon definition from the action model.
    NSInteger numberOfRows = MGSelectorReadIntegerIvar(self, "_numberOfRows");
    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    if (numberOfRows <= 0 || itemsPerRow <= 0) return;

    NSUInteger viewCount = (NSUInteger)numberOfRows * (NSUInteger)itemsPerRow;
    for (NSUInteger index = 0; index < viewCount; index++) {
        UIView *itemView = [self loadSelectorItemView];
        if (!itemView) continue;
        [self addSubview:itemView];
    }

    NSArray<UIView *> *itemViews = self.subviews;
    id actionDefinition = MGSelectorReadObjectIvar(self, "_actionDef");
    NSArray *keyData = MGSelectorSendObject(actionDefinition, @selector(keyDatasArray));
    NSArray *popupLabels = MGSelectorSendObject(actionDefinition, @selector(popupLabelsArray));
    NSArray *popupIcons = MGSelectorSendObject(actionDefinition, @selector(popupIconsArray));
    id iconBundleValue = MGSelectorSendObject(actionDefinition, @selector(iconBundle));

    NSBundle *iconBundle = nil;
    if ([iconBundleValue isKindOfClass:NSBundle.class]) {
        iconBundle = (NSBundle *)iconBundleValue;
    } else if ([iconBundleValue isKindOfClass:NSString.class] &&
               [(NSString *)iconBundleValue length] > 0) {
        iconBundle = [NSBundle bundleWithIdentifier:(NSString *)iconBundleValue];
    }
    if (!iconBundle) {
        iconBundle = [NSBundle gkb_keyboardBundle];
    }

    SEL setKeyDataSelector = NSSelectorFromString(@"setKeyData:");
    SEL labelSelector = NSSelectorFromString(@"label");
    SEL dataSelector = NSSelectorFromString(@"data");
    SEL iconSelector = NSSelectorFromString(@"icon");
    SEL setTextSelector = NSSelectorFromString(@"setText:");
    SEL setAccessibilityIdentifierSelector = NSSelectorFromString(@"setAccessibilityIdentifier:");
    SEL setImageSelector = NSSelectorFromString(@"setImage:");

    NSUInteger itemCount = MIN(viewCount, itemViews.count);
    for (NSUInteger index = 0; index < itemCount; index++) {
        UIView *itemView = itemViews[index];

        // GKBSelectorItemView owns its keyData property; assigning it also
        // lets its original setter update highlighted/background/accessibility.
        id keyDefinition = index < keyData.count ? keyData[index] : nil;
        if ([itemView respondsToSelector:setKeyDataSelector]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                itemView, setKeyDataSelector, keyDefinition
            );
        }

        // popupLabelsArray entries expose their display value through label
        // (or data for the alternate protobuf representation).
        id labelDefinition = index < popupLabels.count ? popupLabels[index] : nil;
        // popup label protobufs expose the actual string through data.
        id labelValue = MGSelectorSendObject(labelDefinition, dataSelector);
        if (![labelValue isKindOfClass:NSString.class]) {
            labelValue = MGSelectorSendObject(labelDefinition, labelSelector);
        }
        if (![labelValue isKindOfClass:NSString.class]) {
            labelValue = nil;
        }

        UIView *labelView = MGSelectorSendObject(itemView, labelSelector);
        if ([labelView respondsToSelector:setTextSelector] && labelValue) {
            NSString *localizedLabel = _GKBLocalizedKeyboardString(labelValue);
            ((void (*)(id, SEL, id))objc_msgSend)(
                labelView, setTextSelector, localizedLabel ?: labelValue
            );
        }

        // The cell identifier is derived from the key data when supplied;
        // otherwise the corresponding localized label is used.
        NSString *accessibilityIdentifier = nil;
        if ([keyDefinition respondsToSelector:@selector(accessibilityLabel)]) {
            accessibilityIdentifier =
                MGSelectorSendObject(keyDefinition, @selector(accessibilityLabel));
        }
        if (accessibilityIdentifier.length == 0) {
            accessibilityIdentifier = labelValue;
        }
        if (accessibilityIdentifier.length > 0 &&
            [itemView respondsToSelector:setAccessibilityIdentifierSelector]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                itemView, setAccessibilityIdentifierSelector, accessibilityIdentifier
            );
        }

        // popupIconsArray is optional and may be shorter than the key-data
        // array. Entries carry their resource name in data; image lookup uses
        // the action's iconBundle or Gboard's keyboard bundle as fallback.
        id iconDefinition = index < popupIcons.count ? popupIcons[index] : nil;
        id iconNameValue = MGSelectorSendObject(iconDefinition, dataSelector);
        if (![iconNameValue isKindOfClass:NSString.class]) {
            iconNameValue = iconDefinition;
        }
        NSString *iconName = [iconNameValue isKindOfClass:NSString.class]
            ? iconNameValue : nil;

        UIView *iconView = MGSelectorSendObject(itemView, iconSelector);
        if (iconName.length > 0 && iconView) {
            UIImage *image = [UIImage imageNamed:iconName
                                         inBundle:iconBundle
                    compatibleWithTraitCollection:nil];
            if (image) {
                image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                if ([iconView respondsToSelector:setImageSelector]) {
                    ((void (*)(id, SEL, id))objc_msgSend)(
                        iconView, setImageSelector, image
                    );
                }
            }
        }
    }
}

@end

@implementation GKBSelectorPopupView (ReconstructedNibLifecycle)

- (UIView *)loadSelectorItemView {
    // IMP 0x1002a0760. Lazily create and cache the UINib using Gboard's
    // keyboard bundle; instantiate it with this popup as owner and return
    // the last top-level view from the nib.
    UINib *nib = MGSelectorReadObjectIvar(self, "_popupLayoutNib");
    if (!nib) {
        NSBundle *bundle = [NSBundle gkb_keyboardBundle];
        nib = [UINib nibWithNibName:self.itemLayout bundle:bundle];
        MGSelectorStoreNibIvar(self, nib);
    }

    NSArray *loadedViews = [nib instantiateWithOwner:self options:nil];
    UIView *itemView = loadedViews.lastObject;
    itemView.translatesAutoresizingMaskIntoConstraints = YES;
    itemView.autoresizingMask = UIViewAutoresizingNone;
    itemView.userInteractionEnabled = NO;
    return itemView;
}

- (void)didMoveToSuperview {
    // IMP 0x1002a069c. The original calls super, then only populates/selects
    // when this popup actually has a superview.
    [super didMoveToSuperview];
    if (!self.superview) return;

    [self populateContent];

    NSInteger numberOfRows = MGSelectorReadIntegerIvar(self, "_numberOfRows");
    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    NSInteger firstColumn = MGSelectorReadIntegerIvar(self, "_firstKeyViewColomn");
    if (numberOfRows <= 0 || itemsPerRow < 0) return;

    NSInteger initialIndex = (numberOfRows - 1) * itemsPerRow + firstColumn;
    [self selectItemByIndex:(NSUInteger)initialIndex];
}

@end

@implementation GKBSelectorPopupView (ReconstructedInitialization)

- (id)initializeWithActionDef:(id)actionDef
                 softKeyView:(UIView *)softKeyView
                  touchPoint:(CGPoint)touchPoint {
    // IMP 0x1002a03f4. Retain/store the action, anchor view and initial touch.
    MGSelectorStoreObjectIvar(self, "_actionDef", actionDef);
    MGSelectorStoreObjectIvar(self, "_anchorView", softKeyView);
    MGSelectorStorePointIvar(self, "_initialTouchPoint", touchPoint);

    NSArray *keyDatas = MGSelectorSendObject(actionDef, @selector(keyDatasArray));
    NSUInteger itemCount = keyDatas.count;
    MGSelectorStoreIntegerIvar(self, "_itemCount", (NSInteger)itemCount);

    NSInteger maxItems = self.maxItemsPerRow;
    // The original uses FCVTPS (round toward +infinity) for both conversions.
    NSInteger numberOfRows = (maxItems > 0)
        ? (NSInteger)ceil((double)itemCount / (double)maxItems) : 0;
    MGSelectorStoreIntegerIvar(self, "_numberOfRows", numberOfRows);

    NSInteger itemsPerRow = (numberOfRows > 0)
        ? (NSInteger)ceil((double)itemCount / (double)numberOfRows) : 0;
    MGSelectorStoreIntegerIvar(self, "_itemsPerRow", itemsPerRow);

    CGRect anchorBounds = softKeyView.bounds;
    if ([softKeyView respondsToSelector:NSSelectorFromString(@"contentBounds")]) {
        id boxedContentBounds = [softKeyView valueForKey:@"contentBounds"];
        if ([boxedContentBounds isKindOfClass:NSValue.class]) {
            anchorBounds = [boxedContentBounds CGRectValue];
        }
    }
    MGSelectorStoreRectIvar(self, "_anchorBounds", anchorBounds);

    CGSize estimatedSize = CGSizeMake(
        CGRectGetWidth(anchorBounds) * (CGFloat)itemsPerRow,
        self.contentHeight * (CGFloat)numberOfRows
    );
    MGSelectorStoreSizeIvar(self, "_estimatedSize", estimatedSize);

    [self resolveLayout];

    Class hapticManagerClass = NSClassFromString(@"GKBHapticFeedbackManager");
    SEL sharedSelector = NSSelectorFromString(@"sharedInstance");
    id hapticManager = nil;
    if ([hapticManagerClass respondsToSelector:sharedSelector]) {
        hapticManager = ((id (*)(id, SEL))objc_msgSend)(hapticManagerClass, sharedSelector);
    }
    SEL prepareSelector = NSSelectorFromString(@"prepareForHapticFeedback");
    if ([hapticManager respondsToSelector:prepareSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(hapticManager, prepareSelector);
    }

    // The IMP returns keyDatasArray[0] when any item exists; otherwise nil.
    return itemCount > 0 ? keyDatas.firstObject : nil;
}

@end

@implementation GKBSelectorPopupView (ReconstructedVerifiedAccessors)

- (BOOL)acceptsTouchEvents {
    // IMP 0x1002a142c.
    return YES;
}

- (CGSize)estimatedSize {
    // IMP 0x1002a1434.
    Ivar ivar = class_getInstanceVariable([self class], "_estimatedSize");
    if (!ivar) return CGSizeZero;
    const uint8_t *bytes = (const uint8_t *)(__bridge const void *)self;
    return *(const CGSize *)(bytes + ivar_getOffset(ivar));
}

- (CGVector)offset {
    // IMP 0x1002a1448.
    return CGVectorMake(self.offsetX, 0.0);
}

- (NSUInteger)position {
    // IMP 0x1002a14a4.
    return 0;
}

- (CGFloat)contentHeight {
    // IMP 0x1002a1714.
    Ivar ivar = class_getInstanceVariable([self class], "_contentHeight");
    if (!ivar) return 0.0;
    const uint8_t *bytes = (const uint8_t *)(__bridge const void *)self;
    return *(const CGFloat *)(bytes + ivar_getOffset(ivar));
}

- (NSInteger)maxItemsPerRow {
    // IMP 0x1002a1724.
    Ivar ivar = class_getInstanceVariable([self class], "_maxItemsPerRow");
    if (!ivar) return 0;
    const uint8_t *bytes = (const uint8_t *)(__bridge const void *)self;
    return *(const NSInteger *)(bytes + ivar_getOffset(ivar));
}

- (NSString *)itemLayout {
    // IMP 0x1002a1734.
    Ivar ivar = class_getInstanceVariable([self class], "_itemLayout");
    return ivar ? object_getIvar(self, ivar) : nil;
}

- (void)setItemLayout:(NSString *)itemLayout {
    // IMP 0x1002a1744. The runtime uses nonatomic-copy property storage.
    Ivar ivar = class_getInstanceVariable([self class], "_itemLayout");
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    objc_storeStrong(storage, [itemLayout copy]);
}

@end
