// GKBSoftKeyView — focused source reconstruction from ARM64 and runtime metadata.
// Not Google's original source.

#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GKBSoftKeyView : UIView
- (int)keyCodeForPressAction;
- (id)softKeyDef;
@end

static id MGSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}
static NSInteger MGSendInteger(id object, SEL selector, NSInteger fallback) {
    if (!object || ![object respondsToSelector:selector]) return fallback;
    return ((NSInteger (*)(id, SEL))objc_msgSend)(object, selector);
}
static BOOL MGSendBool(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return NO;
    return ((BOOL (*)(id, SEL))objc_msgSend)(object, selector);
}

@implementation GKBSoftKeyView (ReconstructedPressAction)

- (int)keyCodeForPressAction {
    // IMP 0x10027b760:
    // softKeyDef.actionsArray -> enumerate action -> action == 2 ->
    // keyDatasArray.firstObject -> hasKeyCode -> keyCode.
    // Default result when no matching action/code is present: 0.
    id definition = [self softKeyDef];
    NSArray *actions = MGSendObject(definition, @selector(actionsArray));
    for (id actionDefinition in actions) {
        if (MGSendInteger(actionDefinition, @selector(action), -1) != 2) continue;
        NSArray *keyDataItems = MGSendObject(actionDefinition, NSSelectorFromString(@"keyDatasArray"));
        id firstKeyData = MGSendObject(keyDataItems, @selector(firstObject));
        if (!MGSendBool(firstKeyData, @selector(hasKeyCode))) continue;
        return (int)MGSendInteger(firstKeyData, @selector(keyCode), 0);
    }
    return 0;
}

@end
