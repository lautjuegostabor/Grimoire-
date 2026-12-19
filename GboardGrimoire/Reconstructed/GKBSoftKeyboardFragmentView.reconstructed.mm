// RECONSTRUCTED INTERFACE / PSEUDOCODE — NOT ORIGINAL GOOGLE SOURCE
// Based on Objective-C runtime metadata and ARM64 disassembly in this folder.

#import <UIKit/UIKit.h>

@interface GKBSoftKeyboardFragmentView : UIView
- (instancetype)initWithStyleDefination:(id)styleDefinition
                    fragmentDefination:(id)fragmentDefinition
                                 styles:(NSMutableDictionary *)styles;
- (void)layoutSubviews;
- (void)createKeys;
- (id)createOneSoftKeyView:(id)keyDefinition
                     style:(id)style
                 className:(NSString *)className;
- (double)resolveSize:(double)size basedOn:(double)basis;
- (CGRect)roundedRect:(CGRect)rect;
@end

/*
Evidence-based reconstruction:

1) initWithStyleDefination:fragmentDefination:styles:
   - calls superclass init;
   - stores the style definition, keyboard fragment definition, and styles dictionary;
   - calls [self createKeys];
   - returns the initialized view.

2) createOneSoftKeyView:style:className:
   - inspects the key/view stub type;
   - resolves a class by name (NSClassFromString) for the applicable path;
   - allocates and initializes a view;
   - marks the created view hidden in the observed path;
   - assigns a restoration identifier derived from the key position;
   - assigns a theme tag based on the restoration identifier.

3) createKeys and layoutSubviews are present as distinct implementations.
   Their full control flow remains to be reconstructed from the corresponding
   disassembly ranges before replacing their behavior.

4) resolveSize:basedOn: and roundedRect: are separate helpers, so sizing and
   key-rectangle shaping are discrete extension points worth examining.

Do not treat this file as drop-in compilable source. Selector spelling and type
annotations follow the binary metadata as closely as practical; object types
are left generic when the original concrete type is not established.
*/
