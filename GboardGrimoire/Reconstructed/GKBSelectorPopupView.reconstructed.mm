// GKBSelectorPopupView — verified simple accessors/contract from ARM64.
// NOT Google's original source. Selection, pagination and layout methods are
// intentionally left to the original Gboard implementation.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@interface GKBSelectorPopupView : UIView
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

@implementation GKBSelectorPopupView (ReconstructedHorizontalOffsetAndPaging)

- (CGFloat)offsetX {
    // IMP 0x1002a1468. ARM64 loads _firstKeyViewColomn, _anchorBounds.origin.x
    // and _itemsPerRow, then computes -(firstColumn * anchorMinX / itemsPerRow).
    NSInteger firstColumn = MGSelectorReadIntegerIvar(self, "_firstKeyViewColomn");
    NSInteger itemsPerRow = MGSelectorReadIntegerIvar(self, "_itemsPerRow");
    CGRect anchorBounds = MGSelectorReadRectIvar(self, "_anchorBounds");
    CGFloat itemWidth = anchorBounds.origin.x / (CGFloat)itemsPerRow;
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
