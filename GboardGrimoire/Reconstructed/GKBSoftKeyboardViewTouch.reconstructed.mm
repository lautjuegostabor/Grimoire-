// RECONSTRUCTED IMPLEMENTATION — NOT GOOGLE'S ORIGINAL SOURCE.
// Evidence: ARM64 IMPs 0x10027f2d4, 0x10027f614, 0x10027fec0, 0x10027ffe4.
// This file is intentionally excluded from the Theos injection target.

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@class GKBSoftKeyView;
@class GKBSoftKeyboardView;

@interface GKBSoftKeyView : UIView
@end

@interface GKBSoftKeyboardView : UIView
- (id)getTouchedViewForTouch:(UITouch *)touch;
- (NSSet<GKBSoftKeyView *> *)nearbyKeysForTouch:(UITouch *)touch;
- (NSArray<GKBSoftKeyView *> *)allSoftKeys;
- (CGFloat)distanceOfPoint:(CGPoint)point toRect:(CGRect)rect;
- (void)addPoint:(CGPoint)point withinRect:(CGRect)rect toSet:(NSMutableSet<GKBSoftKeyView *> *)set;
@end

// This traversal method is present on the Gboard view hierarchy.
// Gboard's traversal controls which descendants are visited; the block itself
// does not add an extra hidden/visibility filter.
@interface UIView (GKBVisibleSubviewTraversal)
- (void)gkb_recursivelyRunBlockForVisibleSubViews:(void (^)(UIView *view))block;
@end

@implementation GKBSoftKeyboardView (ReconstructedTouchHandling)

- (id)getTouchedViewForTouch:(UITouch *)touch {
    // IMP 0x10027f2d4:
    // layoutIfNeeded -> locationInView:self -> hitTest:withEvent:.
    // A direct GKBSoftKeyView hit is returned immediately.
    [self layoutIfNeeded];

    CGPoint point = [touch locationInView:self];
    UIView *hitView = [self hitTest:point withEvent:nil];
    if ([hitView isKindOfClass:GKBSoftKeyView.class]) {
        return hitView;
    }

    // The fallback asks Gboard's visible-subview traversal to visit descendants.
    // The block computes candidate bounds in keyboard coordinates. Captured
    // bestDistance starts at 10.0 and updates only for a strictly smaller
    // distance; equal-distance ties therefore preserve the first candidate.
    __block GKBSoftKeyView *closestKey = nil;
    __block CGFloat bestDistance = 10.0;

    [self gkb_recursivelyRunBlockForVisibleSubViews:^(UIView *candidate) {
        if (![candidate isKindOfClass:GKBSoftKeyView.class]) return;

        CGRect candidateRect = [candidate convertRect:candidate.bounds toView:self];
        CGFloat distance = [self distanceOfPoint:point toRect:candidateRect];
        if (distance < bestDistance) {
            bestDistance = distance;
            closestKey = (GKBSoftKeyView *)candidate;
        }
    }];

    return closestKey;
}

- (NSSet<GKBSoftKeyView *> *)nearbyKeysForTouch:(UITouch *)touch {
    // IMP 0x10027f614:
    // The direct hit is added if it is a key. Four additional points are tested
    // around the hit view in this exact order: X+, X-, Y+, Y-. The offset is
    // hitView.bounds.height * 0.3 (the binary loads a float32 0.3 literal).
    [self layoutIfNeeded];

    NSMutableSet<GKBSoftKeyView *> *nearbyKeys = [NSMutableSet set];
    CGPoint point = [touch locationInView:self];
    UIView *hitView = [self hitTest:point withEvent:nil];

    if ([hitView isKindOfClass:GKBSoftKeyView.class]) {
        [nearbyKeys addObject:(GKBSoftKeyView *)hitView];
    }

    CGRect hitBounds = hitView.bounds;
    CGFloat displacement = CGRectGetHeight(hitBounds) * 0.30000001192092896; // exact float32 literal promoted to double
    CGRect hitRectInKeyboard = [hitView convertRect:hitBounds toView:self];

    [self addPoint:CGPointMake(point.x + displacement, point.y)
        withinRect:hitRectInKeyboard toSet:nearbyKeys];
    [self addPoint:CGPointMake(point.x - displacement, point.y)
        withinRect:hitRectInKeyboard toSet:nearbyKeys];
    [self addPoint:CGPointMake(point.x, point.y + displacement)
        withinRect:hitRectInKeyboard toSet:nearbyKeys];
    [self addPoint:CGPointMake(point.x, point.y - displacement)
        withinRect:hitRectInKeyboard toSet:nearbyKeys];

    return nearbyKeys;
}

- (CGFloat)distanceOfPoint:(CGPoint)point toRect:(CGRect)rect {
    // IMP 0x10027fec0.
    // If the point is aligned with the rectangle on one axis, return the gap
    // on the other axis. A point outside on both axes receives a large sentinel
    // (2147483647.0, decoded from the ARM64 immediate), rather than a diagonal distance.
    CGFloat minX = CGRectGetMinX(rect);
    CGFloat maxX = CGRectGetMaxX(rect);
    CGFloat minY = CGRectGetMinY(rect);
    CGFloat maxY = CGRectGetMaxY(rect);

    BOOL xInside = (point.x >= minX && point.x <= maxX);
    BOOL yInside = (point.y >= minY && point.y <= maxY);

    if (xInside) {
        if (point.y < minY) return minY - point.y;
        if (point.y > maxY) return point.y - maxY;
        return 0.0;
    }

    if (yInside) {
        if (point.x < minX) return minX - point.x;
        if (point.x > maxX) return point.x - maxX;
        return 0.0;
    }

    return 2147483647.0;
}

- (void)addPoint:(CGPoint)point
      withinRect:(CGRect)rect
           toSet:(NSMutableSet<GKBSoftKeyView *> *)set {
    // IMP 0x10027ffe4:
    // If the point is inside the supplied rectangle, no extra hit test is done.
    if (CGRectContainsPoint(rect, point)) return;

    UIView *hitView = [self hitTest:point withEvent:nil];
    if ([hitView isKindOfClass:GKBSoftKeyView.class]) {
        [set addObject:(GKBSoftKeyView *)hitView];
    }
}

@end
