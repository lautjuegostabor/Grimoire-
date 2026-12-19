// GKBSoftKeyCollectionView — ARM64 source-level reconstruction.
// NOT Google's original source. The custom pagination/layout routine is
// documented separately and deliberately not fabricated as a simple grid.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@class GKBSoftKeyView;
@class GKBSoftKeyCollectionViewFlowLayout;

@interface GKBSoftKeyCollectionView : UICollectionView
@property (nonatomic, copy) NSArray *softKeyDefs;
@property (nonatomic, copy) NSString *cellBackgroundImage;
@property (nonatomic) NSUInteger numberOfRowsPerPage;
@property (nonatomic) NSUInteger numberOfColumns;
- (void)lazyInitialization;
@end

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
@end

@implementation GKBSoftKeyCollectionView (ReconstructedDataSourceAndLifecycle)

- (void)setSoftKeyDefs:(NSArray *)definitions {
    // IMP 0x1002a2550.
    // Identity-equal array: keep the current hierarchy and only flash enabled
    // scroll indicators. Changed array: retain the new data, ensure lazy setup,
    // clear generated direct subviews, reload, hide if empty and flash indicators
    // when either scroll indicator is enabled.
    if (self.softKeyDefs == definitions) {
        if (self.showsVerticalScrollIndicator || self.showsHorizontalScrollIndicator) {
            [self flashScrollIndicators];
        }
        return;
    }

    self.softKeyDefs = definitions;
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

/*
 layoutAttributesForCellsInRect: (IMP 0x1002a2b98) is not reproduced as a
 conventional UICollectionViewFlowLayout. ARM64 shows a page-aware custom grid:
 it derives row height from keyboardBodyHeightForOrientation: minus
 keyboardBodyPaddingTopForOrientation:, divided by numberOfRowsPerPage; uses
 the rect's minY/maxY to bound the rows; multiplies rows by numberOfColumns to
 derive item indices; and emits UICollectionViewLayoutAttributes for those
 item indices. The exact row/column frame-origin writes still require final
 stack-slot/selector mapping before replacing the original method.

 contentSize (IMP 0x1002a2e18) also uses the current orientation's keyboard body
 height/padding, numberOfRowsPerPage, numberOfColumns, the data count and bounds
 width. It is not a static grid size. See the companion analysis document.

 This file is intentionally excluded from GboardGrimoire_FILES: it is source
 reconstruction for review, not compiled or tested code.
*/
