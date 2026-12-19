// GKBSoftKeyCollectionView — ARM64 source-level reconstruction.
// NOT Google's original source. The page-aware layout is reconstructed from
// IMP 0x1002a2b98; it deliberately preserves ARM64's conversion directions.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <math.h>
#include <stdint.h>

@class GKBSoftKeyView;
@class GKBSoftKeyCollectionViewFlowLayout;

static NSUInteger MGFCVTZU(double value) {
    // ARM64 FCVTZU: round toward zero; NaN/negative saturate to 0.
    if (isnan(value) || value <= 0.0) return 0;
    if (!isfinite(value) || value >= (double)NSUIntegerMax) return NSUIntegerMax;
    return (NSUInteger)value;
}

static NSUInteger MGFCVTPU(double value) {
    // ARM64 FCVTPU: round toward +infinity; NaN/negative saturate to 0.
    if (isnan(value) || value <= 0.0) return 0;
    if (!isfinite(value)) return NSUIntegerMax;
    double rounded = ceil(value);
    if (rounded >= (double)NSUIntegerMax) return NSUIntegerMax;
    return (NSUInteger)rounded;
}

@interface GKBSoftKeyCollectionView : UICollectionView
- (NSArray *)softKeyDefs;
- (void)setSoftKeyDefs:(NSArray *)definitions;
@property (nonatomic, copy) NSString *cellBackgroundImage;
@property (nonatomic) NSUInteger numberOfRowsPerPage;
@property (nonatomic) NSUInteger numberOfColumns;
- (void)lazyInitialization;
- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForCellsInRect:(CGRect)rect;
- (CGSize)contentSize;
@end

@interface GKBDisplayUtilities : NSObject
+ (NSInteger)currentOrientation;
@end

@interface GKBKeyboardHeightsUtilities : NSObject
+ (CGFloat)keyboardBodyPaddingTopForOrientation:(NSInteger)orientation;
+ (CGFloat)keyboardBodyHeightForOrientation:(NSInteger)orientation;
@end

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
@end

@implementation GKBSoftKeyCollectionView (ReconstructedDataSourceAndLifecycle)

- (NSArray *)softKeyDefs {
    Ivar ivar = class_getInstanceVariable([self class], "_softkeys");
    return ivar ? object_getIvar(self, ivar) : nil;
}


- (void)setSoftKeyDefs:(NSArray *)definitions {
    // IMP 0x1002a2550.
    // Identity-equal array: keep the current hierarchy and only flash enabled
    // scroll indicators. Changed array: retain the new data, ensure lazy setup,
    // clear generated direct subviews, reload, hide if empty and flash indicators
    // when either scroll indicator is enabled.
    NSArray *currentDefinitions = [self softKeyDefs];
    if (currentDefinitions == definitions) {
        if (self.showsVerticalScrollIndicator || self.showsHorizontalScrollIndicator) {
            [self flashScrollIndicators];
        }
        return;
    }

    Ivar softkeysIvar = class_getInstanceVariable([self class], "_softkeys");
    if (softkeysIvar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(softkeysIvar));
        objc_storeStrong(storage, definitions);
    }
    [self lazyInitialization];

    [[self.subviews copy] makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [self reloadData];
    self.hidden = (definitions.count == 0);

    if (self.showsVerticalScrollIndicator || self.showsHorizontalScrollIndicator) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self flashScrollIndicators];
        });
    }
}

- (void)lazyInitialization {
    // IMP 0x1002a26f0.
    Ivar initializedIvar = class_getInstanceVariable([self class], "_initialized");
    BOOL initialized = initializedIvar
        ? *(BOOL *)((uint8_t *)(__bridge void *)self + ivar_getOffset(initializedIvar))
        : NO;
    if (initialized) return;

    self.delaysContentTouches = NO;
    if (initializedIvar) {
        *(BOOL *)((uint8_t *)(__bridge void *)self + ivar_getOffset(initializedIvar)) = YES;
    }

    self.delegate = (id<UICollectionViewDelegate>)self;
    self.dataSource = (id<UICollectionViewDataSource>)self;
    [self registerClass:UICollectionViewCell.class forCellWithReuseIdentifier:@"cell"];

    GKBSoftKeyCollectionViewFlowLayout *layout =
        [[GKBSoftKeyCollectionViewFlowLayout alloc] init];
    layout.delegate = self;
    self.collectionViewLayout = layout;
}

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    // IMP 0x1002a2b70.
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView
     numberOfItemsInSection:(NSInteger)section {
    // IMP 0x1002a2b78.
    return (NSInteger)self.softKeyDefs.count;
}

- (BOOL)collectionView:(UICollectionView *)collectionView
shouldHighlightItemAtIndexPath:(NSIndexPath *)indexPath {
    // IMP 0x1002a2b90.
    return NO;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    // IMP 0x1002a27e8.
    UICollectionViewCell *cell =
        [collectionView dequeueReusableCellWithReuseIdentifier:@"cell"
                                                  forIndexPath:indexPath];

    UIView *contentView = cell.contentView;
    GKBSoftKeyView *keyView = (GKBSoftKeyView *)contentView.subviews.firstObject;
    if (![keyView isKindOfClass:GKBSoftKeyView.class]) {
        keyView = [[GKBSoftKeyView alloc] init];
        [contentView addSubview:keyView];
        keyView.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint gkb_activateFullWidthAndHeightConstraints:keyView];
    }

    if (indexPath.item < self.softKeyDefs.count) {
        keyView.softKeyDef = self.softKeyDefs[indexPath.item];
    } else {
        keyView.softKeyDef = nil;
    }
    cell.userInteractionEnabled = NO;
    return cell;
}

@end

@implementation GKBSoftKeyCollectionView (ReconstructedContentSize)

- (CGSize)contentSize {
    // IMP 0x1002a2e18.
    // Row count is computed as float32(count / numberOfColumns), then
    // rounded toward +infinity (FCVTPU); do not replace with integer ceilDiv.
    NSInteger orientation = [GKBDisplayUtilities currentOrientation];
    CGFloat topPadding =
        [GKBKeyboardHeightsUtilities keyboardBodyPaddingTopForOrientation:orientation];
    CGFloat bodyHeight =
        [GKBKeyboardHeightsUtilities keyboardBodyHeightForOrientation:orientation];

    CGFloat rowHeight = (bodyHeight - topPadding) / (CGFloat)self.numberOfRowsPerPage;
    float rowCountAsFloat = (float)((double)[self softKeyDefs].count / (double)self.numberOfColumns);
    NSUInteger rowCount = (NSUInteger)ceilf(rowCountAsFloat);
    return CGSizeMake(CGRectGetWidth(self.bounds), rowHeight * rowCount);
}

@end

@implementation GKBSoftKeyCollectionView (ReconstructedVisibleGridLayout)

- (NSArray<UICollectionViewLayoutAttributes *> *)layoutAttributesForCellsInRect:(CGRect)rect {
    // IMP 0x1002a2b98.
    NSInteger orientation = [GKBDisplayUtilities currentOrientation];
    CGFloat topPadding =
        [GKBKeyboardHeightsUtilities keyboardBodyPaddingTopForOrientation:orientation];
    CGFloat bodyHeight =
        [GKBKeyboardHeightsUtilities keyboardBodyHeightForOrientation:orientation];

    NSUInteger columns = self.numberOfColumns;
    NSUInteger rowsPerPage = self.numberOfRowsPerPage;
    if (columns == 0 || rowsPerPage == 0) return @[];

    CGFloat rowHeight = (bodyHeight - topPadding) / (CGFloat)rowsPerPage;
    CGFloat columnWidth = CGRectGetWidth(self.bounds) / (CGFloat)columns;
    if (rowHeight <= 0.0 || columnWidth <= 0.0) return @[];

    // IMP 0x1002a2b98 uses FCVTZU for minY and FCVTPU for maxY.
    // This is a half-open visible row interval [firstRow, endRow), with the
    // architecture's saturating unsigned-conversion behavior preserved.
    NSUInteger firstRow = MGFCVTZU(CGRectGetMinY(rect) / rowHeight);
    NSUInteger endRow = MGFCVTPU(CGRectGetMaxY(rect) / rowHeight);

    NSMutableArray<UICollectionViewLayoutAttributes *> *attributes =
        [NSMutableArray array];
    NSUInteger itemCount = [self softKeyDefs].count;

    for (NSUInteger row = firstRow; row < endRow; row++) {
        NSUInteger firstItem = row * columns;
        if (firstItem >= itemCount) break;

        for (NSUInteger column = 0; column < columns; column++) {
            NSUInteger item = firstItem + column;
            if (item >= itemCount) break;

            NSIndexPath *indexPath = [self indexPathForItem:(NSInteger)item inSection:0];
            UICollectionViewLayoutAttributes *itemAttributes =
                [UICollectionViewLayoutAttributes layoutAttributesForCellWithIndexPath:indexPath];

            CGRect frame = CGRectMake(columnWidth * (CGFloat)column,
                                      rowHeight * (CGFloat)row,
                                      columnWidth,
                                      rowHeight);
            itemAttributes.frame = frame;
            [attributes addObject:itemAttributes];
        }
    }

    return attributes;
}

@end

