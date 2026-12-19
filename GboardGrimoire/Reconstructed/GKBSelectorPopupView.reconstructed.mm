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
- (NSUInteger)position;
- (CGFloat)contentHeight;
- (NSInteger)maxItemsPerRow;
- (NSString *)itemLayout;
- (void)setItemLayout:(NSString *)itemLayout;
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
