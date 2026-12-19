// GKBKeyboardViewContainerView — source-level reconstruction from original ARM64.
// This is NOT Google's original source. It preserves the original touch-forwarding
// contract and is excluded from the current Theos injection target.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

@protocol GKBKeyboardViewContainerViewDelegate <NSObject>
- (void)keyboardViewHolder:(id)holder touched:(NSSet<UITouch *> *)touches withAction:(NSInteger)action;
@end

@interface NSLayoutConstraint (GKBFullSizeActivation)
+ (void)gkb_activateFullWidthAndHeightConstraints:(UIView *)view;
@end

@interface GKBKeyboardViewContainerView : UIView
@property (nonatomic, weak) UIView *keyboardView;
@property (nonatomic, weak) id<GKBKeyboardViewContainerViewDelegate> delegate;
- (void)activate;
- (void)deactivate;
@end

static NSMutableSet<UITouch *> *MGCurrentTouches(GKBKeyboardViewContainerView *view) {
    Ivar ivar = class_getInstanceVariable([view class], "_currentTouches");
    return ivar ? object_getIvar(view, ivar) : nil;
}

@implementation GKBKeyboardViewContainerView (ReconstructedTouchRouting)

- (instancetype)init {
    // IMP 0x1002d1f4c.
    self = [super init];
    if (!self) return nil;
    Ivar touchesIvar = class_getInstanceVariable([self class], "_currentTouches");
    if (touchesIvar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(touchesIvar));
        objc_storeStrong(storage, [NSMutableSet set]);
    }
    self.multipleTouchEnabled = YES;
    return self;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002d1fdc. Keep the active touch set and notify delegate action 1.
    [MGCurrentTouches(self) unionSet:touches];
    id<GKBKeyboardViewContainerViewDelegate> delegate = self.delegate;
    [delegate keyboardViewHolder:self touched:touches withAction:1];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002d2068. Movement is forwarded as action 2.
    id<GKBKeyboardViewContainerViewDelegate> delegate = self.delegate;
    [delegate keyboardViewHolder:self touched:touches withAction:2];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002d20d4. Remove finished touches and forward action 3.
    [MGCurrentTouches(self) minusSet:touches];
    id<GKBKeyboardViewContainerViewDelegate> delegate = self.delegate;
    [delegate keyboardViewHolder:self touched:touches withAction:3];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002d2160. Remove cancelled touches and forward action 4.
    [MGCurrentTouches(self) minusSet:touches];
    id<GKBKeyboardViewContainerViewDelegate> delegate = self.delegate;
    [delegate keyboardViewHolder:self touched:touches withAction:4];
}

- (void)setDelegate:(id<GKBKeyboardViewContainerViewDelegate>)delegate {
    // IMP 0x1002d21ec. Weak-store the delegate. When touches are already active,
    // force layout and immediately synchronize the delegate using action 0.
    Ivar ivar = class_getInstanceVariable([self class], "_delegate");
    if (ivar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
        objc_storeWeak(storage, delegate);
    }

    NSSet<UITouch *> *activeTouches = MGCurrentTouches(self);
    if (activeTouches.count > 0) {
        [self layoutIfNeeded];
        [self.delegate keyboardViewHolder:self touched:activeTouches withAction:0];
    }
}

- (void)setKeyboardView:(UIView *)keyboardView {
    // IMP 0x1002d228c.
    UIView *previousView = self.keyboardView;
    previousView.hidden = YES;

    Ivar ivar = class_getInstanceVariable([self class], "_keyboardView");
    if (ivar) {
        id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
        objc_storeWeak(storage, keyboardView);
    }

    keyboardView.translatesAutoresizingMaskIntoConstraints = NO;
    previousView.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *oldSuperview = keyboardView.superview;
    if (oldSuperview != self) {
        [keyboardView removeFromSuperview];
        [self addSubview:keyboardView];
        [NSLayoutConstraint gkb_activateFullWidthAndHeightConstraints:keyboardView];
    }
}

- (void)activate {
    // IMP 0x1002d23d4.
    self.userInteractionEnabled = YES;
}

- (void)deactivate {
    // IMP 0x1002d23e4. Remove all child views, disable events and discard touches.
    [self.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    self.userInteractionEnabled = NO;
    [MGCurrentTouches(self) removeAllObjects];
}

@end

@implementation GKBKeyboardViewContainerView (ReconstructedWeakAccessors)

- (UIView *)keyboardView {
    Ivar ivar = class_getInstanceVariable([self class], "_keyboardView");
    if (!ivar) return nil;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    return objc_loadWeakRetained(storage);
}

- (id<GKBKeyboardViewContainerViewDelegate>)delegate {
    Ivar ivar = class_getInstanceVariable([self class], "_delegate");
    if (!ivar) return nil;
    id *storage = (id *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar));
    return objc_loadWeakRetained(storage);
}

@end
