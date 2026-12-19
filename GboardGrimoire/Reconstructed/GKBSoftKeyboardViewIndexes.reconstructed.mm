// GKBSoftKeyboardView — lazy view-index reconstruction from Keyboard.ipa ARM64.
// Based on IMPs 0x10027fb94 (allSoftKeys) and 0x10027fd34
// (allSoftKeyListHolders). Not Google's original source.

#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GKBSoftKeyboardView : UIView
- (NSMutableDictionary *)allSoftKeys;
- (NSMutableDictionary *)allSoftKeyListHolders;
@end

@interface UIView (GKBOriginalRecursiveTraversal)
- (void)gkb_recursivelyRunBlockForAllSubViews:(void (^)(UIView *view))block;
@end

static id MGGetIvarObject(id object, const char *name) {
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    return ivar ? object_getIvar(object, ivar) : nil;
}

static void MGSetIvarObject(id object, const char *name, id value) {
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (ivar) object_setIvar(object, ivar, value);
}

@implementation GKBSoftKeyboardView (ReconstructedViewIndexes)

- (NSMutableDictionary *)allSoftKeys {
    NSMutableDictionary *index = MGGetIvarObject(self, "_allSoftKeys");
    if (index.count == 0) {
        index = [NSMutableDictionary dictionary];
        MGSetIvarObject(self, "_allSoftKeys", index);

        [self gkb_recursivelyRunBlockForAllSubViews:^(UIView *view) {
            if (![view isKindOfClass:NSClassFromString(@"GKBSoftKeyView")]) return;
            NSString *identifier = view.restorationIdentifier;
            if (identifier.length == 0) return;
            index[identifier] = view;
        }];
    }
    return index;
}

- (NSMutableDictionary *)allSoftKeyListHolders {
    NSMutableDictionary *index = MGGetIvarObject(self, "_allSoftkeyListHolders");
    if (index.count == 0) {
        index = [NSMutableDictionary dictionary];
        MGSetIvarObject(self, "_allSoftkeyListHolders", index);

        Protocol *holderProtocol = NSProtocolFromString(@"GKBSoftkeyListHolder");
        [self gkb_recursivelyRunBlockForAllSubViews:^(UIView *view) {
            if (!holderProtocol || ![view conformsToProtocol:holderProtocol]) return;
            NSString *identifier = view.restorationIdentifier;
            if (identifier.length == 0) return;
            index[identifier] = view;
        }];
    }
    return index;
}

@end
