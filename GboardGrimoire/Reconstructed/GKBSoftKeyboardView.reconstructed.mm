// GKBSoftKeyboardView — source reconstruction from Keyboard.ipa ARM64.
// This is not Google's original source. Reconstructed method:
// setSoftKeyDefs:toViewWithId: (IMP 0x10027f198).

#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GKBSoftKeyboardView : UIView
- (NSMutableDictionary *)allSoftKeys;
- (NSMutableDictionary *)allSoftKeyListHolders;
- (void)setSoftKeyDefs:(NSArray *)definitions toViewWithId:(id)viewID;
@end

@interface GKBSoftKeyView : UIView
- (void)setSoftKeyDef:(id)definition;
@end

@interface GKBSoftKeyListHolder : UIView
- (void)setSoftKeyDefs:(NSArray *)definitions;
@end

@implementation GKBSoftKeyboardView (ReconstructedSetDefinitions)

- (void)setSoftKeyDefs:(NSArray *)definitions toViewWithId:(id)viewID {
    // ARM64 register/selector flow:
    // 1. allSoftKeys[viewID] -> an individual key view, if present.
    // 2. If found, send setSoftKeyDef:firstObject(definitions).
    // 3. Otherwise, allSoftKeyListHolders[viewID] receives setSoftKeyDefs:.
    // 4. In either branch, call setNeedsLayout on this keyboard view.
    id keyView = self.allSoftKeys[viewID];

    if (keyView) {
        id firstDefinition = definitions.firstObject;
        if ([keyView respondsToSelector:@selector(setSoftKeyDef:)]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                keyView, @selector(setSoftKeyDef:), firstDefinition
            );
        }
    } else {
        id listHolder = self.allSoftKeyListHolders[viewID];
        if ([listHolder respondsToSelector:@selector(setSoftKeyDefs:)]) {
            ((void (*)(id, SEL, id))objc_msgSend)(
                listHolder, @selector(setSoftKeyDefs:), definitions
            );
        }
    }

    [self setNeedsLayout];
}

@end
