// GKBSoftKeyCollectionViewFlowLayout — source reconstruction from ARM64.
// NOT Google's original source. This forwards geometry requests to the
// delegate collection-view object, which owns the keyboard-specific grid math.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@class GKBSoftKeyCollectionView;

@interface GKBSoftKeyCollectionViewFlowLayout : UICollectionViewFlowLayout
@property (nonatomic, weak) GKBSoftKeyCollectionView *delegate;
@end

@interface GKBSoftKeyCollectionView (GKBCollectionGeometry)
- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForCellsInRect:(CGRect)rect;
- (CGSize)contentSize;
@end

@implementation GKBSoftKeyCollectionViewFlowLayout (ReconstructedDelegateRouting)

- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForElementsInRect:(CGRect)rect {
    // IMP 0x1002a23f4.
    return [self.delegate layoutAttributesForCellsInRect:rect];
}

- (CGSize)collectionViewContentSize {
    // IMP 0x1002a2474.
    CGSize size = [self.delegate contentSize];
    if (size.width == 0.0 && size.height == 0.0) {
        return [super collectionViewContentSize];
    }
    return size;
}

- (GKBSoftKeyCollectionView *)delegate {
    Ivar ivar = class_getInstanceVariable([self class], "_delegate");
    if (!ivar) return nil;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    return objc_loadWeakRetained(storage);
}

- (void)setDelegate:(GKBSoftKeyCollectionView *)delegate {
    Ivar ivar = class_getInstanceVariable([self class], "_delegate");
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    objc_storeWeak(storage, delegate);
}

@end
