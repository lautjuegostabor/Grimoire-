// GKBSoftKeyListView — reconstructed from Keyboard.ipa ARM64.
// Source-level reconstruction, not Google's original source. Excluded from
// the active Theos injection target until independently compiled and tested.
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

@class GKBSoftKeyView;
@class GKBKeyboardViewContainerView;

@protocol GKBSoftkeyListHolder <NSObject>
- (void)setSoftKeyDefs:(NSArray *)definitions;
@end

@interface GKBSoftKeyView : UIView
@property (nonatomic, strong) id softKeyDef;
@end

@interface GKBSoftKeyListView : UITableView <GKBSoftkeyListHolder, UITableViewDataSource, UITableViewDelegate>
- (void)commonInit;
- (void)setSoftKeyDefs:(NSArray *)definitions;
- (UIView *)keyboardViewContainer;
@end

@interface NSLayoutConstraint (GKBFullSizeActivation)
+ (void)gkb_activateFullWidthAndHeightConstraints:(UIView *)view;
@end

static void MGListStoreSoftKeys(GKBSoftKeyListView *view, NSArray *keys) {
    Ivar ivar = class_getInstanceVariable([view class], "_softkeys");
    if (!ivar) return;
    id *storage = (id *)((uint8_t *)(__bridge void *)view + ivar_getOffset(ivar));
    objc_storeStrong(storage, keys);
}

static NSArray *MGListSoftKeys(GKBSoftKeyListView *view) {
    Ivar ivar = class_getInstanceVariable([view class], "_softkeys");
    return ivar ? object_getIvar(view, ivar) : nil;
}

@implementation GKBSoftKeyListView (ReconstructedListLifecycle)

- (instancetype)init {
    // IMP 0x1002a2f94.
    struct objc_super superInfo = { .receiver = self, .super_class = UITableView.class };
    id result = ((id (*)(struct objc_super *, SEL))objc_msgSendSuper)(
        &superInfo, @selector(init)
    );
    if (result) [result commonInit];
    return result;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    // IMP 0x1002a2fec.
    struct objc_super superInfo = { .receiver = self, .super_class = UITableView.class };
    id result = ((id (*)(struct objc_super *, SEL, id))objc_msgSendSuper)(
        &superInfo, @selector(initWithCoder:), coder
    );
    if (result) [result commonInit];
    return result;
}

- (instancetype)initWithFrame:(CGRect)frame {
    // IMP 0x1002a3044.
    struct objc_super superInfo = { .receiver = self, .super_class = UITableView.class };
    id result = ((id (*)(struct objc_super *, SEL, CGRect))objc_msgSendSuper)(
        &superInfo, @selector(initWithFrame:), frame
    );
    if (result) [result commonInit];
    return result;
}

- (void)willMoveToWindow:(UIWindow *)window {
    // IMP 0x1002a309c. The background becomes clear only when attaching.
    struct objc_super superInfo = { .receiver = self, .super_class = UITableView.class };
    ((void (*)(struct objc_super *, SEL, id))objc_msgSendSuper)(
        &superInfo, @selector(willMoveToWindow:), window
    );
    if (window) self.backgroundColor = UIColor.clearColor;
}

- (void)commonInit {
    // IMP 0x1002a3120.
    [self registerClass:UITableViewCell.class forCellReuseIdentifier:@"cell"];
    self.dataSource = self;
    self.tableFooterView = [[UIView alloc] init];
    self.userInteractionEnabled = NO;
    self.delegate = self;
}

- (void)setSoftKeyDefs:(NSArray *)definitions {
    // IMP 0x1002a31dc.
    MGListStoreSoftKeys(self, definitions);
    self.userInteractionEnabled = (definitions.count != 0);
    [self reloadData];
}

@end

@implementation GKBSoftKeyListView (ReconstructedTableDataSource)

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    // IMP 0x1002a3480.
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    // IMP 0x1002a3488.
    return MGListSoftKeys(self).count;
}

- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    // IMP 0x1002a34a0.
    return NO;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    // IMP 0x1002a3264.
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
    UIView *contentView = cell.contentView;
    GKBSoftKeyView *keyView = contentView.subviews.firstObject;

    if (!keyView) {
        keyView = [[GKBSoftKeyView alloc] init];
        [contentView addSubview:keyView];
        keyView.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint gkb_activateFullWidthAndHeightConstraints:keyView];
    }

    NSArray *definitions = MGListSoftKeys(self);
    keyView.softKeyDef = indexPath.item < definitions.count
        ? definitions[indexPath.item] : nil;
    cell.userInteractionEnabled = NO;
    return cell;
}

@end

@implementation GKBSoftKeyListView (ReconstructedTouchForwarding)

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002a34a8. Preserve UITableView behavior then relay to the keyboard container.
    [super touchesBegan:touches withEvent:event];
    [self.keyboardViewContainer touchesBegan:touches withEvent:event];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002a355c.
    [super touchesMoved:touches withEvent:event];
    [self.keyboardViewContainer touchesMoved:touches withEvent:event];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002a3610.
    [super touchesEnded:touches withEvent:event];
    [self.keyboardViewContainer touchesEnded:touches withEvent:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    // IMP 0x1002a36c4.
    [super touchesCancelled:touches withEvent:event];
    [self.keyboardViewContainer touchesCancelled:touches withEvent:event];
}

- (UIView *)keyboardViewContainer {
    // IMP 0x1002a3778. Walk the superview chain and return the first
    // GKBKeyboardViewContainerView encountered, otherwise nil.
    Class containerClass = NSClassFromString(@"GKBKeyboardViewContainerView");
    UIView *candidate = self.superview;
    while (candidate) {
        if (containerClass && [candidate isKindOfClass:containerClass]) {
            return candidate;
        }
        candidate = candidate.superview;
    }
    return nil;
}

@end
