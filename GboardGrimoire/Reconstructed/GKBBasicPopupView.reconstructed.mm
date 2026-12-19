// GKBBasicPopupView — source-level reconstruction from Keyboard.ipa ARM64.
// This is NOT Google's original source. The visual layer may style its label
// and surface, but must preserve these size/touch contracts.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@class GKBActionDef;
@class GKBKeyData;

@interface GKBBasicPopupView : UIView
- (id)initializeWithActionDef:(GKBActionDef *)actionDef
                 softKeyView:(UIView *)softKeyView
                   touchPoint:(CGPoint)touchPoint;
- (id)handleTouch:(id)touch;
- (void)reset;
- (BOOL)acceptsTouchEvents;
- (CGSize)estimatedSize;
- (CGVector)offset;
- (NSUInteger)position;
- (UILabel *)popupLabel;
- (void)setPopupLabel:(UILabel *)label;
- (CGFloat)contentHeight;
@end

static id MGPopupGetObjectIvar(id object, const char *name) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    return ivar ? object_getIvar(object, ivar) : nil;
}

static void MGPopupStoreObjectIvar(id object, const char *name, id value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

static void MGPopupStoreCGSize(id object, const char *name, CGSize value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    CGSize *storage = (CGSize *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    *storage = value;
}

static void MGPopupStoreCGFloat(id object, const char *name, CGFloat value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    CGFloat *storage = (CGFloat *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    *storage = value;
}

static id MGPopupSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

@implementation GKBBasicPopupView (ReconstructedPopupContract)

- (id)initializeWithActionDef:(GKBActionDef *)actionDef
                 softKeyView:(UIView *)softKeyView
                   touchPoint:(CGPoint)touchPoint {
    // IMP 0x100291bb0.
    // Store anchor/key data, show the first popup label, and measure it against
    // the anchor's content bounds (or plain bounds if no contentBounds getter).
    (void)touchPoint;

    MGPopupStoreObjectIvar(self, "_anchorView", softKeyView);

    NSArray *keyDatas = MGPopupSendObject(actionDef, @selector(keyDatasArray));
    GKBKeyData *keyData = keyDatas.count ? keyDatas[0] : nil;
    MGPopupStoreObjectIvar(self, "_keyData", keyData);

    NSArray *popupLabels = MGPopupSendObject(actionDef, @selector(popupLabelsArray));
    NSString *labelText = popupLabels.count ? popupLabels[0] : nil;
    self.popupLabel.text = labelText;

    CGRect measureBounds = softKeyView.bounds;
    SEL contentBoundsSelector = NSSelectorFromString(@"contentBounds");
    if ([softKeyView respondsToSelector:contentBoundsSelector]) {
        NSValue *value = [softKeyView valueForKey:@"contentBounds"];
        if ([value isKindOfClass:NSValue.class]) {
            measureBounds = value.CGRectValue;
        }
    }

    CGFloat measuredWidth = CGRectGetWidth(measureBounds);
    CGFloat contentHeight = self.contentHeight;
    MGPopupStoreCGSize(self, "_estimatedSize", CGSizeMake(measuredWidth, contentHeight));
    return self;
}

- (id)handleTouch:(id)touch {
    // IMP 0x100291dac — return the retained key data associated with this popup.
    (void)touch;
    return MGPopupGetObjectIvar(self, "_keyData");
}

- (void)reset {
    // IMP 0x100291dbc — release anchor, key data and height constraint; empty label.
    MGPopupStoreObjectIvar(self, "_anchorView", nil);
    MGPopupStoreObjectIvar(self, "_keyData", nil);
    MGPopupStoreObjectIvar(self, "_heightConstraint", nil);
    self.popupLabel.text = nil;
}

- (BOOL)acceptsTouchEvents {
    // IMP 0x100291e30.
    return NO;
}

- (CGSize)estimatedSize {
    // IMP 0x100291e38.
    Ivar ivar = class_getInstanceVariable([self class], "_estimatedSize");
    return ivar ? *(CGSize *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar))
                : CGSizeZero;
}

- (CGVector)offset {
    // IMP 0x100291e4c.
    return CGVectorMake(0.0, 0.0);
}

- (NSUInteger)position {
    // IMP 0x100291e58.
    return 0;
}

- (UILabel *)popupLabel {
    // IMP 0x100291e60.
    return MGPopupGetObjectIvar(self, "_popupLabel");
}

- (void)setPopupLabel:(UILabel *)label {
    // IMP 0x100291e70.
    MGPopupStoreObjectIvar(self, "_popupLabel", label);
}

- (CGFloat)contentHeight {
    // IMP 0x100291e84.
    Ivar ivar = class_getInstanceVariable([self class], "_contentHeight");
    return ivar ? *(CGFloat *)((uint8_t *)(__bridge void *)self + ivar_getOffset(ivar)) : 0.0;
}

@end
