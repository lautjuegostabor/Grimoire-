// GKBSpaceSoftKeyView — methods reconstructed from Keyboard.ipa ARM64.
// This is source-level analysis, not Google's original source and is excluded
// from the active Theos target.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

extern NSString *_GKBLocalizedForInputLanguageForKeyboardString(NSString *input);

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
- (NSDictionary *)idToViewDict;
- (void)setSoftKeyDef:(id)definition;
@end

@interface GKBLanguageDownloader : NSObject
+ (instancetype)sharedInstance;
- (NSArray *)enabledLanguages;
@end

@interface GKBSpaceSoftKeyView : GKBSoftKeyView
@property (nonatomic, strong) UILabel *captionLabel;
- (void)updateLabel:(NSArray *)languages;
- (void)updateLabelText;
- (void)updateCaptionLabel:(NSString *)text;
- (void)updateLabel:(NSArray *)languages;
@end

static id MGSpaceSendObject(id object, SEL selector) {
    if (!object || ![object respondsToSelector:selector]) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static void MGSpaceStoreObjectIvar(id object, const char *name, id value) {
    Ivar ivar = class_getInstanceVariable([object class], name);
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)object + ivar_getOffset(ivar));
    objc_storeStrong(storage, value);
}

@implementation GKBSpaceSoftKeyView (ReconstructedLanguageLabel)

- (void)updateLabel:(NSArray *)languages {
    // IMP 0x100281324.
    // Gboard hides the language caption when fewer than two input languages
    // are enabled. For a single supplied language it uses the localized
    // SPACE_KEY_TITLE. For multiple entries it takes each entry's language,
    // converts HINGLISH to HI, de-duplicates while preserving order, and joins
    // the values with a single space.
    NSArray *enabledLanguages = [[GKBLanguageDownloader sharedInstance] enabledLanguages];
    NSString *labelText = @"";

    if (enabledLanguages.count >= 2) {
        if (languages.count <= 1) {
            labelText = _GKBLocalizedForInputLanguageForKeyboardString(@"SPACE_KEY_TITLE");
        } else {
            NSMutableOrderedSet<NSString *> *orderedLanguages = [NSMutableOrderedSet orderedSet];
            for (id languageEntry in languages) {
                NSString *language = MGSpaceSendObject(languageEntry, @selector(language));
                if (![language isKindOfClass:NSString.class] || language.length == 0) continue;
                if ([language isEqualToString:@"HINGLISH"]) language = @"HI";
                [orderedLanguages addObject:language];
            }
            labelText = [[orderedLanguages array] componentsJoinedByString:@" "];
        }
    }

    MGSpaceStoreObjectIvar(self, "_labelText", labelText ?: @"");
    [self updateLabelText];
}

@end

@implementation GKBSpaceSoftKeyView (ReconstructedSpacebarBehavior)

- (void)updateCaptionLabel:(NSString *)text {
    // IMP 0x10028162c.
    self.captionLabel.text = text;
}

- (void)setSoftKeyDef:(id)definition {
    // IMP 0x100281698. Preserve the base class's definition update.
    struct objc_super superInfo = {
        .receiver = self,
        .super_class = GKBSoftKeyView.class
    };
    ((void (*)(struct objc_super *, SEL, id))objc_msgSendSuper)(
        &superInfo, @selector(setSoftKeyDef:), definition
    );

    NSString *identifier = MGSpaceSendObject(definition, @selector(id_p));
    if ([identifier isEqualToString:@"softkey_force_touch"]) {
        UIView *labelView = self.idToViewDict[@"label"];
        SEL setText = @selector(setText:);
        if ([labelView respondsToSelector:setText]) {
            ((void (*)(id, SEL, id))objc_msgSend)(labelView, setText, @"");
        }
        self.captionLabel.hidden = YES;
    } else {
        [self updateLabelText];
        self.captionLabel.hidden = NO;
    }
}

- (void)setFrame:(CGRect)frame {
    // IMP 0x100281818. The caption occupies a bottom-aligned strip whose
    // height is the current font point size plus exactly 3 points.
    struct objc_super superInfo = {
        .receiver = self,
        .super_class = GKBSoftKeyView.class
    };
    ((void (*)(struct objc_super *, SEL, CGRect))objc_msgSendSuper)(
        &superInfo, @selector(setFrame:), frame
    );

    UILabel *caption = self.captionLabel;
    CGFloat captionHeight = caption.font.pointSize + 3.0;
    CGRect captionFrame = CGRectMake(
        0.0,
        CGRectGetHeight(frame) - captionHeight,
        CGRectGetWidth(frame),
        captionHeight
    );
    caption.frame = captionFrame;
}

- (void)updateLabelText {
    // IMP 0x10028191c. Ensure a nonnil cached label string, then update the
    // content view indexed under the "label" restoration identifier.
    Ivar labelTextIvar = class_getInstanceVariable([self class], "_labelText");
    id currentText = labelTextIvar ? object_getIvar(self, labelTextIvar) : nil;
    if (!currentText) {
        MGSpaceStoreObjectIvar(self, "_labelText", @"");
        currentText = @"";
    }

    UIView *labelView = self.idToViewDict[@"label"];
    SEL setText = @selector(setText:);
    if ([labelView respondsToSelector:setText]) {
        ((void (*)(id, SEL, id))objc_msgSend)(labelView, setText, currentText);
    }
}

- (UILabel *)captionLabel {
    // IMP 0x1002819bc. Lazily create and retain a centered candidate-language
    // label, using Gboard's medium font at 20 points and a 0.7 transform.
    Ivar captionIvar = class_getInstanceVariable([self class], "_captionLabel");
    UILabel *caption = captionIvar ? object_getIvar(self, captionIvar) : nil;
    if (!caption) {
        caption = [[UILabel alloc] init];
        [caption setThemeTag:@"text_candidate"];

        UIFont *font = [UIFont gkb_mediumFontOfSize:20.0];
        caption.font = font;
        caption.transform = CGAffineTransformMakeScale(0.7, 0.7);
        caption.textAlignment = NSTextAlignmentCenter;
        MGSpaceStoreObjectIvar(self, "_captionLabel", caption);
    }

    if (!caption.superview) [self addSubview:caption];
    return caption;
}

- (void)setCaptionLabel:(UILabel *)captionLabel {
    // IMP 0x100281b04 — strong storage of _captionLabel.
    MGSpaceStoreObjectIvar(self, "_captionLabel", captionLabel);
}

@end

