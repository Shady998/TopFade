#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static id pref(NSString *key) {
    return (__bridge_transfer id)CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.shady.topfade"));
}

static CGFloat fadeHeight = 50;
static CGFloat strength = 0.8;
static BOOL useBlur = YES;

@interface TFGradient : UIView
@end
@implementation TFGradient
+ (Class)layerClass { return [CAGradientLayer class]; }
@end

@interface TFView : UIView
@property (nonatomic, strong) UIVisualEffectView *blur;
@property (nonatomic, strong) TFGradient *blurMask;
@property (nonatomic, strong) TFGradient *tint;
@end

@implementation TFView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;  // touches pass straight through
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        self.layer.zPosition = 10000;
        if (useBlur) {
            _blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial]];
            _blurMask = [TFGradient new];
            ((CAGradientLayer *)_blurMask.layer).colors = @[ (id)UIColor.blackColor.CGColor, (id)UIColor.clearColor.CGColor ];
            _blur.maskView = _blurMask;
            [self addSubview:_blur];
        }
        _tint = [TFGradient new];
        [self addSubview:_tint];
        [self updateColors];
    }
    return self;
}

// Follows light and dark mode.
- (void)updateColors {
    UIColor *base = [UIColor.systemBackgroundColor resolvedColorWithTraitCollection:self.traitCollection];
    ((CAGradientLayer *)_tint.layer).colors = @[ (id)[base colorWithAlphaComponent:strength].CGColor,
                                                 (id)[base colorWithAlphaComponent:0].CGColor ];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self updateColors];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _blur.frame = self.bounds;
    _blurMask.frame = self.bounds;
    _tint.frame = self.bounds;
}
@end

static void addFade(UIWindow *window) {
    if (!window || window.windowLevel != UIWindowLevelNormal) return;
    if ([NSStringFromClass(window.class) containsString:@"Keyboard"] || [NSStringFromClass(window.class) containsString:@"TextEffects"]) return;
    for (UIView *v in window.subviews)
        if ([v isKindOfClass:[TFView class]]) return;
    [window addSubview:[[TFView alloc] initWithFrame:CGRectMake(0, 0, window.bounds.size.width, fadeHeight)]];
}

%ctor {
    @autoreleasepool {
        NSString *app = NSBundle.mainBundle.bundleIdentifier;
        if (!app || [app isEqualToString:@"com.apple.springboard"]) return;

        BOOL selected = [pref(app) boolValue];
        NSString *extra = pref(@"extra");
        if (!selected && [extra isKindOfClass:[NSString class]]) {
            for (NSString *item in [extra componentsSeparatedByString:@","])
                if ([[item stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet] isEqualToString:app]) selected = YES;
        }
        if (!selected) return;

        if (pref(@"height")) fadeHeight = [pref(@"height") doubleValue];
        if (pref(@"strength")) strength = [pref(@"strength") doubleValue];
        if (pref(@"blur")) useBlur = [pref(@"blur") boolValue];

        [NSNotificationCenter.defaultCenter addObserverForName:UIWindowDidBecomeKeyNotification object:nil
            queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) { addFade(note.object); }];
    }
}
