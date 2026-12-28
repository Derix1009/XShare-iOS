#import "XSUIHelpers.h"
#import "XSModels.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <QuartzCore/QuartzCore.h>

@implementation XSThemePalette @end

static UIColor *XSIOS6PinstripeColor(BOOL dark) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(6, 6), YES, 0.0f);
    [(dark ? [UIColor colorWithRed:0.10 green:0.11 blue:0.13 alpha:1] : [UIColor colorWithRed:0.80 green:0.83 blue:0.86 alpha:1]) setFill];
    UIRectFill(CGRectMake(0, 0, 6, 6));
    [(dark ? [UIColor colorWithRed:0.13 green:0.14 blue:0.17 alpha:1] : [UIColor colorWithRed:0.77 green:0.80 blue:0.84 alpha:1]) setFill];
    UIRectFill(CGRectMake(0, 0, 2, 6));
    UIImage *t = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [UIColor colorWithPatternImage:t];
}

static UIImage *XSIOS6GlossBar(BOOL dark) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(4, 44), YES, 0.0f);
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = dark ? @[
        (id)[UIColor colorWithRed:0.24 green:0.25 blue:0.27 alpha:1].CGColor,
        (id)[UIColor colorWithRed:0.14 green:0.15 blue:0.17 alpha:1].CGColor,
        (id)[UIColor colorWithRed:0.09 green:0.10 blue:0.12 alpha:1].CGColor
    ] : @[
        (id)[UIColor colorWithRed:0.65 green:0.73 blue:0.82 alpha:1].CGColor,
        (id)[UIColor colorWithRed:0.42 green:0.53 blue:0.66 alpha:1].CGColor,
        (id)[UIColor colorWithRed:0.31 green:0.43 blue:0.57 alpha:1].CGColor
    ];
    CGFloat locs[] = {0.0f, 0.5f, 1.0f};
    CGGradientRef g = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, locs);
    CGContextDrawLinearGradient(c, g, CGPointZero, CGPointMake(0, 44), 0);
    CGGradientRelease(g); CGColorSpaceRelease(cs);
    [[UIColor colorWithWhite:1.0 alpha:0.28] setFill]; UIRectFill(CGRectMake(0, 0, 4, 1));
    [[UIColor colorWithWhite:0.0 alpha:0.35] setFill]; UIRectFill(CGRectMake(0, 43, 4, 1));
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img resizableImageWithCapInsets:UIEdgeInsetsMake(1, 0, 1, 0)];
}

XSThemePalette *XSCurrentPalette(UIView *view) {
    XSAppSettings *s = [XSAppSettings shared];
    UITraitCollection *traits = [view respondsToSelector:@selector(traitCollection)] ? view.traitCollection : nil;
    BOOL dark = [s isDarkForTraitCollection:traits];
    BOOL ios6 = (s.visualStyle == XSVisualStyleIOS6);
    BOOL glass = (s.visualStyle == XSVisualStyleLiquidGlass);
    UIColor *accent = [s currentAccentColor];
    XSThemePalette *p = [[XSThemePalette alloc] init];
    p.dark = dark; p.glass = glass; p.ios6 = ios6;
    p.accent = (ios6 && !dark) ? [UIColor colorWithRed:0.18 green:0.46 blue:0.84 alpha:1] : accent;

    if (ios6) {
        p.background = XSIOS6PinstripeColor(dark);
        p.card = dark ? [UIColor colorWithRed:0.16 green:0.17 blue:0.20 alpha:1] : [UIColor whiteColor];
        p.cardEmphasized = dark ? [UIColor colorWithRed:0.18 green:0.23 blue:0.31 alpha:1] : [UIColor colorWithRed:0.93 green:0.96 blue:1 alpha:1];
        p.navBar = dark ? [UIColor colorWithWhite:0.12 alpha:1] : [UIColor colorWithRed:0.36 green:0.48 blue:0.62 alpha:1];
        p.navTitle = [UIColor whiteColor]; p.tabBarBg = [UIColor colorWithWhite:0.10 alpha:1];
        p.text = dark ? [UIColor whiteColor] : [UIColor colorWithWhite:0.10 alpha:1];
        p.subtext = dark ? [UIColor colorWithWhite:0.68 alpha:1] : [UIColor colorWithWhite:0.38 alpha:1];
        p.border = dark ? [UIColor colorWithWhite:0.30 alpha:1] : [UIColor colorWithWhite:0.68 alpha:1];
        p.separator = dark ? [UIColor colorWithWhite:0.24 alpha:1] : [UIColor colorWithWhite:0.82 alpha:1];
        p.bubbleIncoming = p.card;
        p.bubbleOutgoing = dark ? [UIColor colorWithRed:0.16 green:0.36 blue:0.65 alpha:1] : [UIColor colorWithRed:0.78 green:0.91 blue:0.66 alpha:1];
        return p;
    }
    if (dark) {
        p.background = [UIColor colorWithRed:0.06 green:0.06 blue:0.07 alpha:1];
        p.card = glass ? [UIColor colorWithRed:0.13 green:0.13 blue:0.15 alpha:0.84] : [UIColor colorWithRed:0.11 green:0.11 blue:0.12 alpha:1];
        p.cardEmphasized = [accent colorWithAlphaComponent:0.22];
        p.navBar = [UIColor colorWithRed:0.09 green:0.09 blue:0.10 alpha:1];
        p.navTitle = [UIColor whiteColor];
        p.tabBarBg = [UIColor colorWithRed:0.10 green:0.10 blue:0.12 alpha:0.55];
        p.text = [UIColor whiteColor]; p.subtext = [UIColor colorWithWhite:0.62 alpha:1];
        p.border = [UIColor colorWithWhite:1.0 alpha:glass ? 0.18 : 0.10];
        p.separator = [UIColor colorWithWhite:0.20 alpha:1];
        p.bubbleIncoming = [UIColor colorWithRed:0.15 green:0.15 blue:0.17 alpha:1];
        p.bubbleOutgoing = accent;
    } else {
        p.background = [UIColor colorWithRed:0.95 green:0.95 blue:0.97 alpha:1];
        p.card = glass ? [UIColor colorWithWhite:1.0 alpha:0.84] : [UIColor whiteColor];
        p.cardEmphasized = [accent colorWithAlphaComponent:0.12];
        p.navBar = [UIColor colorWithWhite:0.98 alpha:1];
        p.navTitle = [UIColor colorWithWhite:0.08 alpha:1];
        p.tabBarBg = [UIColor colorWithWhite:1.0 alpha:0.55];
        p.text = [UIColor colorWithWhite:0.08 alpha:1]; p.subtext = [UIColor colorWithWhite:0.44 alpha:1];
        p.border = [UIColor colorWithWhite:0.0 alpha:glass ? 0.12 : 0.08];
        p.separator = [UIColor colorWithWhite:0.86 alpha:1];
        p.bubbleIncoming = [UIColor whiteColor]; p.bubbleOutgoing = accent;
    }
    return p;
}

CGFloat XSTopSafeInset(UIViewController *vc) {
    CGFloat top = 0.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([vc.view respondsToSelector:@selector(safeAreaInsets)]) top = vc.view.safeAreaInsets.top;
#endif
    if (top <= 0.0f) {
        if (vc.navigationController && !vc.navigationController.navigationBar.translucent) return 0.0f;
        CGFloat sbH = [UIApplication sharedApplication].statusBarHidden ? 0.0f : [UIApplication sharedApplication].statusBarFrame.size.height;
        CGFloat navH = (vc.navigationController && !vc.navigationController.navigationBarHidden) ? vc.navigationController.navigationBar.frame.size.height : 0.0f;
        top = sbH + navH;
    }
    return top;
}
CGFloat XSBottomSafeInset(UIViewController *vc) {
    CGFloat bot = 0.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([vc.view respondsToSelector:@selector(safeAreaInsets)]) bot = vc.view.safeAreaInsets.bottom;
#endif
    if (bot <= 0.0f && vc.tabBarController && !vc.tabBarController.tabBar.hidden) bot = vc.tabBarController.tabBar.frame.size.height;
    return bot;
}

void XSSpringAnimate(NSTimeInterval duration, void (^animations)(void), void (^completion)(BOOL finished)) {
    if (![XSAppSettings shared].animationsEnabled) {
        if (animations) animations();
        if (completion) completion(YES);
        return;
    }
    if ([UIView respondsToSelector:@selector(animateWithDuration:delay:usingSpringWithDamping:initialSpringVelocity:options:animations:completion:)]) {
        [UIView animateWithDuration:duration delay:0 usingSpringWithDamping:0.74f initialSpringVelocity:0.55f options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState animations:animations completion:completion];
    } else {
        [UIView animateWithDuration:0.22 animations:animations completion:completion];
    }
}

@interface XSPressAnimHelper : NSObject
@end
@implementation XSPressAnimHelper
+ (instancetype)shared { static XSPressAnimHelper *h; static dispatch_once_t t; dispatch_once(&t, ^{ h = [[self alloc] init]; }); return h; }
- (void)down:(UIControl *)c { XSSpringAnimate(0.22, ^{ c.transform = CGAffineTransformMakeScale(0.965f, 0.965f); }, nil); }
- (void)up:(UIControl *)c { XSSpringAnimate(0.32, ^{ c.transform = CGAffineTransformIdentity; }, nil); }
@end

void XSAttachPressAnimation(UIControl *control) {
    XSPressAnimHelper *h = [XSPressAnimHelper shared];
    [control removeTarget:h action:NULL forControlEvents:UIControlEventAllTouchEvents];
    [control addTarget:h action:@selector(down:) forControlEvents:UIControlEventTouchDown];
    [control addTarget:h action:@selector(up:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
}

static void XSRemoveGloss(UIView *v) {
    for (CALayer *l in [v.layer.sublayers copy]) if ([l.name isEqualToString:@"XSGlossLayer"]) [l removeFromSuperlayer];
}
void XSStyleCard(UIView *card, XSThemePalette *pal, BOOL emphasized, CGFloat radius) {
    XSRemoveGloss(card);
    card.backgroundColor = emphasized ? pal.cardEmphasized : pal.card;
    card.layer.cornerRadius = pal.ios6 ? MIN(radius, 11.0f) : radius;
    card.layer.borderWidth = 1.0f;
    card.layer.borderColor = (emphasized && !pal.ios6 ? [pal.accent colorWithAlphaComponent:0.42] : pal.border).CGColor;
    card.clipsToBounds = YES;
    if (pal.glass && !pal.ios6) {
        CAGradientLayer *shine = [CAGradientLayer layer];
        shine.name = @"XSGlossLayer"; shine.frame = CGRectMake(0, 0, 1000, 18);
        shine.colors = @[(id)[UIColor colorWithWhite:1 alpha:(pal.dark ? 0.08 : 0.36)].CGColor, (id)[UIColor clearColor].CGColor];
        [card.layer insertSublayer:shine atIndex:0];
    }
}
void XSStyleButton(UIButton *btn, XSThemePalette *pal, BOOL primary) {
    XSRemoveGloss(btn);
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:15.0f];
    XSAttachPressAnimation(btn);
    if (pal.ios6) {
        btn.layer.cornerRadius = 9.0f; btn.layer.borderWidth = 1.0f; btn.clipsToBounds = YES;
        btn.layer.borderColor = (primary ? [UIColor colorWithRed:0.12 green:0.28 blue:0.55 alpha:1] : pal.border).CGColor;
        if (primary) {
            btn.backgroundColor = [UIColor colorWithRed:0.19 green:0.47 blue:0.86 alpha:1];
            [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
            [btn setTitleShadowColor:[UIColor colorWithWhite:0 alpha:0.45] forState:UIControlStateNormal];
            btn.titleLabel.shadowOffset = CGSizeMake(0, -1);
        } else {
            btn.backgroundColor = pal.card; [btn setTitleColor:pal.text forState:UIControlStateNormal];
            btn.titleLabel.shadowOffset = CGSizeZero;
        }
        CAGradientLayer *shine = [CAGradientLayer layer];
        shine.name = @"XSGlossLayer"; shine.frame = CGRectMake(0, 0, 800, 26);
        shine.colors = @[(id)[UIColor colorWithWhite:1 alpha:primary ? 0.38 : (pal.dark ? 0.14 : 0.65)].CGColor, (id)[UIColor colorWithWhite:1 alpha:0.05].CGColor];
        [btn.layer insertSublayer:shine atIndex:0];
        return;
    }
    btn.titleLabel.shadowOffset = CGSizeZero; btn.layer.cornerRadius = 18.0f;
    if (primary) {
        btn.backgroundColor = pal.accent; [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal]; btn.layer.borderWidth = 0;
        if (pal.glass) {
            CAGradientLayer *shine = [CAGradientLayer layer];
            shine.name = @"XSGlossLayer"; shine.frame = CGRectMake(0, 0, 800, 22);
            shine.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.22].CGColor, (id)[UIColor clearColor].CGColor];
            [btn.layer insertSublayer:shine atIndex:0];
        }
    } else { btn.backgroundColor = pal.card; [btn setTitleColor:pal.text forState:UIControlStateNormal]; btn.layer.borderWidth = 1; btn.layer.borderColor = pal.border.CGColor; }
}
void XSApplyNavBarStyle(UINavigationBar *bar, XSThemePalette *pal) {
    if (!bar) return;
    bar.tintColor = pal.ios6 ? [UIColor whiteColor] : pal.accent;
    if (pal.ios6) {
        if ([bar respondsToSelector:@selector(setBackgroundImage:forBarMetrics:)]) [bar setBackgroundImage:XSIOS6GlossBar(pal.dark) forBarMetrics:UIBarMetricsDefault];
        NSShadow *sh = [[NSShadow alloc] init]; sh.shadowColor = [UIColor colorWithWhite:0 alpha:0.55]; sh.shadowOffset = CGSizeMake(0, -1);
        bar.titleTextAttributes = @{NSForegroundColorAttributeName: [UIColor whiteColor], NSShadowAttributeName: sh};
        bar.barStyle = UIBarStyleBlack; return;
    }
    if ([bar respondsToSelector:@selector(setBackgroundImage:forBarMetrics:)]) [bar setBackgroundImage:nil forBarMetrics:UIBarMetricsDefault];
    if ([bar respondsToSelector:@selector(setBarTintColor:)]) bar.barTintColor = pal.navBar;
    bar.barStyle = pal.dark ? UIBarStyleBlack : UIBarStyleDefault;
    bar.titleTextAttributes = @{NSForegroundColorAttributeName: pal.navTitle};
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    Class appCls = NSClassFromString(@"UINavigationBarAppearance");
    if (appCls && [bar respondsToSelector:@selector(setStandardAppearance:)]) {
        UINavigationBarAppearance *ap = [[appCls alloc] init]; [ap configureWithOpaqueBackground];
        ap.backgroundColor = pal.navBar; ap.titleTextAttributes = @{NSForegroundColorAttributeName: pal.navTitle};
        bar.standardAppearance = ap;
        if ([bar respondsToSelector:@selector(setScrollEdgeAppearance:)]) bar.scrollEdgeAppearance = ap;
    }
#endif
}
void XSApplyWindowTheme(UIWindow *win, XSThemePalette *pal) {
    if (!win) return;
    win.backgroundColor = pal.background;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    if ([win respondsToSelector:@selector(setOverrideUserInterfaceStyle:)]) {
        XSThemeMode m = [XSAppSettings shared].themeMode;
        win.overrideUserInterfaceStyle = (m == XSThemeModeDark) ? UIUserInterfaceStyleDark : (m == XSThemeModeLight ? UIUserInterfaceStyleLight : UIUserInterfaceStyleUnspecified);
    }
#endif
}

@interface XSLegacyAlertDelegate : NSObject <UIAlertViewDelegate>
@property (nonatomic, copy) void (^handler)(BOOL yes);
@end
@implementation XSLegacyAlertDelegate
static NSMutableArray *XSActiveAlerts;
- (void)alertView:(UIAlertView *)av clickedButtonAtIndex:(NSInteger)bi { if (self.handler) self.handler(bi != av.cancelButtonIndex); [XSActiveAlerts removeObject:self]; }
@end

void XSShowAlert(UIViewController *vc, NSString *t, NSString *m) { XSShowConfirm(vc, t, m, @"ОК", nil, nil); }
void XSShowConfirm(UIViewController *vc, NSString *t, NSString *m, NSString *yT, NSString *nT, void (^h)(BOOL yes)) {
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls && vc) {
        id ac = [alertCls alertControllerWithTitle:t message:m preferredStyle:1]; Class actCls = NSClassFromString(@"UIAlertAction");
        if (nT.length > 0) [ac addAction:[actCls actionWithTitle:nT style:1 handler:^(id a) { if (h) h(NO); }]];
        [ac addAction:[actCls actionWithTitle:yT ?: @"ОК" style:0 handler:^(id a) { if (h) h(YES); }]];
        [vc presentViewController:ac animated:YES completion:nil];
    } else {
        if (!XSActiveAlerts) XSActiveAlerts = [NSMutableArray array];
        XSLegacyAlertDelegate *d = [[XSLegacyAlertDelegate alloc] init]; d.handler = h; [XSActiveAlerts addObject:d];
        [[[UIAlertView alloc] initWithTitle:t message:m delegate:d cancelButtonTitle:nT ?: yT otherButtonTitles:(nT ? yT : nil), nil] show];
    }
}

UIImage *XSGenerateQRImage(NSString *payload, CGFloat size) {
    Class fCls = NSClassFromString(@"CIFilter"); if (payload.length == 0 || !fCls) return nil;
    CIFilter *f = [fCls filterWithName:@"CIQRCodeGenerator"]; if (!f) return nil;
    [f setValue:[payload dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"]; [f setValue:@"M" forKey:@"inputCorrectionLevel"];
    CIImage *ci = [f outputImage]; if (!ci) return nil;
    CGRect ext = ci.extent; CGFloat sc = MAX(1.0f, floorf((float)(size / ext.size.width))); CGRect outR = CGRectMake(0, 0, ext.size.width * sc, ext.size.height * sc);
    CGImageRef cg = [[CIContext contextWithOptions:nil] createCGImage:ci fromRect:ext]; if (!cg) return nil;
    UIGraphicsBeginImageContextWithOptions(outR.size, YES, 0.0f); CGContextRef g = UIGraphicsGetCurrentContext(); CGContextSetInterpolationQuality(g, kCGInterpolationNone);
    CGContextTranslateCTM(g, 0, outR.size.height); CGContextScaleCTM(g, 1, -1); CGContextDrawImage(g, outR, cg);
    UIImage *res = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); CGImageRelease(cg); return res;
}

static UIImage *XSDrawIcon(void (^b)(void)) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(24, 24), NO, 0.0f); [[UIColor blackColor] setStroke]; [[UIColor blackColor] setFill]; b();
    UIImage *i = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); return i;
}
UIImage *XSTabIconSend(void) { return XSDrawIcon(^{ UIBezierPath *p = [UIBezierPath bezierPath]; [p moveToPoint:CGPointMake(3,12)]; [p addLineToPoint:CGPointMake(21,4)]; [p addLineToPoint:CGPointMake(14,20)]; [p addLineToPoint:CGPointMake(11,13)]; [p closePath]; p.lineWidth = 1.8f; [p stroke]; }); }
UIImage *XSTabIconChat(void) { return XSDrawIcon(^{ UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(3,4,18,13) cornerRadius:4]; p.lineWidth = 1.8f; [p stroke]; UIBezierPath *t = [UIBezierPath bezierPath]; [t moveToPoint:CGPointMake(7,17)]; [t addLineToPoint:CGPointMake(6,21)]; [t addLineToPoint:CGPointMake(11,17)]; t.lineWidth = 1.8f; [t stroke]; }); }
UIImage *XSTabIconProfile(void) { return XSDrawIcon(^{ UIBezierPath *h = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(8,3,8,8)]; h.lineWidth = 1.8f; [h stroke]; UIBezierPath *b = [UIBezierPath bezierPath]; [b moveToPoint:CGPointMake(4,21)]; [b addCurveToPoint:CGPointMake(20,21) controlPoint1:CGPointMake(4,14) controlPoint2:CGPointMake(20,14)]; b.lineWidth = 1.8f; [b stroke]; }); }

UIImage *XSBadgeIconGitHub(void) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(32, 32), NO, 0.0f);
    [[UIColor colorWithRed:0.14 green:0.16 blue:0.18 alpha:1] setFill]; [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0,0,32,32)] fill];
    CGContextRef ctx = UIGraphicsGetCurrentContext(); CGContextSaveGState(ctx); CGContextTranslateCTM(ctx, 4, 4); [[UIColor whiteColor] setFill];
    UIBezierPath *gh = [UIBezierPath bezierPath];
    [gh moveToPoint:CGPointMake(12.0,2.0)]; [gh addCurveToPoint:CGPointMake(2.0,12.26) controlPoint1:CGPointMake(6.48,2.0) controlPoint2:CGPointMake(2.0,6.59)];
    [gh addCurveToPoint:CGPointMake(8.84,21.99) controlPoint1:CGPointMake(2.0,16.78) controlPoint2:CGPointMake(4.86,20.62)];
    [gh addCurveToPoint:CGPointMake(9.50,21.37) controlPoint1:CGPointMake(9.34,22.08) controlPoint2:CGPointMake(9.50,21.78)];
    [gh addLineToPoint:CGPointMake(9.50,19.37)]; [gh addCurveToPoint:CGPointMake(6.14,18.08) controlPoint1:CGPointMake(6.72,19.99) controlPoint2:CGPointMake(6.14,18.08)];
    [gh addCurveToPoint:CGPointMake(5.04,16.64) controlPoint1:CGPointMake(5.68,16.90) controlPoint2:CGPointMake(5.04,16.64)];
    [gh addCurveToPoint:CGPointMake(5.12,16.36) controlPoint1:CGPointMake(4.14,16.01) controlPoint2:CGPointMake(5.12,16.36)];
    [gh addCurveToPoint:CGPointMake(6.65,17.42) controlPoint1:CGPointMake(6.12,16.43) controlPoint2:CGPointMake(6.65,17.42)];
    [gh addCurveToPoint:CGPointMake(9.56,18.23) controlPoint1:CGPointMake(7.55,18.99) controlPoint2:CGPointMake(9.00,18.54)];
    [gh addCurveToPoint:CGPointMake(10.22,16.82) controlPoint1:CGPointMake(9.65,17.56) controlPoint2:CGPointMake(9.91,17.10)];
    [gh addCurveToPoint:CGPointMake(5.84,11.96) controlPoint1:CGPointMake(8.00,16.57) controlPoint2:CGPointMake(5.84,15.69)];
    [gh addCurveToPoint:CGPointMake(6.87,8.99) controlPoint1:CGPointMake(5.84,10.89) controlPoint2:CGPointMake(6.21,9.75)];
    [gh addCurveToPoint:CGPointMake(6.97,6.06) controlPoint1:CGPointMake(6.77,8.73) controlPoint2:CGPointMake(6.42,7.67)];
    [gh addCurveToPoint:CGPointMake(9.72,7.12) controlPoint1:CGPointMake(6.97,6.06) controlPoint2:CGPointMake(7.81,5.79)];
    [gh addCurveToPoint:CGPointMake(14.28,7.12) controlPoint1:CGPointMake(11.18,6.70) controlPoint2:CGPointMake(12.82,6.70)];
    [gh addCurveToPoint:CGPointMake(17.03,6.06) controlPoint1:CGPointMake(16.19,5.79) controlPoint2:CGPointMake(17.03,6.06)];
    [gh addCurveToPoint:CGPointMake(17.13,8.99) controlPoint1:CGPointMake(17.58,7.67) controlPoint2:CGPointMake(17.23,8.73)];
    [gh addCurveToPoint:CGPointMake(18.16,11.96) controlPoint1:CGPointMake(17.79,9.75) controlPoint2:CGPointMake(18.16,10.89)];
    [gh addCurveToPoint:CGPointMake(13.76,16.82) controlPoint1:CGPointMake(18.16,15.70) controlPoint2:CGPointMake(15.99,16.56)];
    [gh addCurveToPoint:CGPointMake(14.50,18.89) controlPoint1:CGPointMake(14.16,17.17) controlPoint2:CGPointMake(14.50,17.85)];
    [gh addLineToPoint:CGPointMake(14.50,21.37)]; [gh addCurveToPoint:CGPointMake(15.17,21.99) controlPoint1:CGPointMake(14.50,21.78) controlPoint2:CGPointMake(14.67,22.09)];
    [gh addCurveToPoint:CGPointMake(22.0,12.26) controlPoint1:CGPointMake(19.14,20.62) controlPoint2:CGPointMake(22.0,16.78)];
    [gh addCurveToPoint:CGPointMake(12.0,2.0) controlPoint1:CGPointMake(22.0,6.59) controlPoint2:CGPointMake(17.52,2.0)];
    [gh closePath]; [gh fill]; CGContextRestoreGState(ctx);
    UIImage *i = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); return i;
}
UIImage *XSBadgeIconTelegram(void) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(32, 32), NO, 0.0f);
    [[UIColor colorWithRed:0.15 green:0.65 blue:0.91 alpha:1] setFill]; [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0,0,32,32)] fill];
    CGContextRef ctx = UIGraphicsGetCurrentContext(); CGContextSaveGState(ctx); CGContextTranslateCTM(ctx, 3, 4); [[UIColor whiteColor] setFill];
    UIBezierPath *tg = [UIBezierPath bezierPath];
    [tg moveToPoint:CGPointMake(20.6,5.1)]; [tg addLineToPoint:CGPointMake(4.0,11.5)]; [tg addCurveToPoint:CGPointMake(4.1,13.0) controlPoint1:CGPointMake(3.2,11.8) controlPoint2:CGPointMake(3.3,12.7)];
    [tg addLineToPoint:CGPointMake(8.3,14.3)]; [tg addLineToPoint:CGPointMake(18.1,8.2)]; [tg addCurveToPoint:CGPointMake(18.5,8.6) controlPoint1:CGPointMake(18.5,7.9) controlPoint2:CGPointMake(18.8,8.3)];
    [tg addLineToPoint:CGPointMake(10.6,15.8)]; [tg addLineToPoint:CGPointMake(10.3,19.7)]; [tg addCurveToPoint:CGPointMake(11.4,19.3) controlPoint1:CGPointMake(10.8,19.7) controlPoint2:CGPointMake(11.1,19.5)];
    [tg addLineToPoint:CGPointMake(13.6,17.2)]; [tg addLineToPoint:CGPointMake(17.8,20.3)]; [tg addCurveToPoint:CGPointMake(19.3,19.4) controlPoint1:CGPointMake(18.5,20.8) controlPoint2:CGPointMake(19.1,20.5)];
    [tg addLineToPoint:CGPointMake(21.9,6.2)]; [tg addCurveToPoint:CGPointMake(20.6,5.1) controlPoint1:CGPointMake(22.1,5.3) controlPoint2:CGPointMake(21.3,4.8)];
    [tg closePath]; [tg fill]; CGContextRestoreGState(ctx);
    UIImage *i = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); return i;
}
UIImage *XSBadgeIconSite(void) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(32, 32), NO, 0.0f);
    [[UIColor colorWithRed:0.12 green:0.56 blue:0.95 alpha:1] setFill]; [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0,0,32,32)] fill];
    [[UIColor whiteColor] setStroke];
    UIBezierPath *g = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(8,8,16,16)]; g.lineWidth = 1.6f; [g stroke];
    UIBezierPath *v = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(12,8,8,16)]; v.lineWidth = 1.3f; [v stroke];
    UIBezierPath *h = [UIBezierPath bezierPath]; [h moveToPoint:CGPointMake(8,16)]; [h addLineToPoint:CGPointMake(24,16)]; h.lineWidth = 1.3f; [h stroke];
    UIImage *i = UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); return i;
}

@interface XSQRScannerViewController () <AVCaptureMetadataOutputObjectsDelegate>
@property (nonatomic, strong) AVCaptureSession *session;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *previewLayer;
@property (nonatomic, assign) BOOL handled;
@end
@implementation XSQRScannerViewController
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"Сканер QR"; self.view.backgroundColor = [UIColor blackColor];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть" style:UIBarButtonItemStylePlain target:self action:@selector(closeTapped)];
    Class mCls = NSClassFromString(@"AVCaptureMetadataOutput"); AVCaptureDevice *cam = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    AVCaptureDeviceInput *inp = cam ? [AVCaptureDeviceInput deviceInputWithDevice:cam error:nil] : nil;
    if (!mCls || !inp) { UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(24,120,self.view.bounds.size.width-48,90)]; l.numberOfLines = 0; l.textColor = [UIColor whiteColor]; l.textAlignment = (NSTextAlignment)1; l.text = @"Камера недоступна."; [self.view addSubview:l]; return; }
    self.session = [[AVCaptureSession alloc] init]; [self.session addInput:inp];
    AVCaptureMetadataOutput *out = [[mCls alloc] init]; [self.session addOutput:out];
    [out setMetadataObjectsDelegate:self queue:dispatch_get_main_queue()];
    if ([out.availableMetadataObjectTypes containsObject:@"org.iso.QRCode"]) out.metadataObjectTypes = @[@"org.iso.QRCode"];
    self.previewLayer = [AVCaptureVideoPreviewLayer layerWithSession:self.session]; self.previewLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    self.previewLayer.frame = self.view.bounds; [self.view.layer addSublayer:self.previewLayer];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{ [self.session startRunning]; });
}
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; self.previewLayer.frame = self.view.bounds; }
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; if (self.session.isRunning) [self.session stopRunning]; }
- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)captureOutput:(AVCaptureOutput *)o didOutputMetadataObjects:(NSArray *)objs fromConnection:(AVCaptureConnection *)c {
    if (self.handled) return;
    for (id obj in objs) if ([obj respondsToSelector:@selector(stringValue)]) {
        NSString *v = [obj performSelector:@selector(stringValue)];
        if (v.length > 0) { self.handled = YES; [self.session stopRunning]; [self dismissViewControllerAnimated:YES completion:^{ if (self.onScanned) self.onScanned(v); }]; break; }
    }
}
@end

@interface XSFlappyCanvas : UIView
@property (nonatomic, assign) CGFloat planeY, pipeX, gapCenter;
@property (nonatomic, strong) UIColor *accent;
@end
@implementation XSFlappyCanvas
- (void)drawRect:(CGRect)r {
    [self.accent setFill]; CGFloat w = r.size.width, h = r.size.height, px = self.pipeX*w, pw = w*0.12f, gt = (self.gapCenter-0.19f)*h, gb = (self.gapCenter+0.19f)*h;
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(px,0,pw,MAX(0,gt)) cornerRadius:10] fill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(px,gb,pw,MAX(0,h-gb)) cornerRadius:10] fill];
    CGFloat x = w*0.25f, y = self.planeY*h; UIBezierPath *p = [UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(x-18,y-9)]; [p addLineToPoint:CGPointMake(x+20,y)]; [p addLineToPoint:CGPointMake(x-18,y+9)]; [p addLineToPoint:CGPointMake(x-7,y)]; [p closePath]; [p fill];
}
@end
@implementation XSFlappyGameViewController { XSFlappyCanvas *_c; UILabel *_sL, *_hL; CADisplayLink *_l; CFTimeInterval _lt; CGFloat _v; NSInteger _sc; BOOL _st, _ov, _pa; }
- (void)viewDidLoad {
    [super viewDidLoad]; XSThemePalette *pal = XSCurrentPalette(self.view); self.view.backgroundColor = pal.background; self.title = @"Полёт XShare";
    XSApplyNavBarStyle(self.navigationController.navigationBar, pal);
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть" style:UIBarButtonItemStylePlain target:self action:@selector(cl)];
    CGFloat topY = XSTopSafeInset(self) + 12.0f;
    _sL = [[UILabel alloc] initWithFrame:CGRectMake(20,topY,self.view.bounds.size.width-40,28)]; _sL.autoresizingMask = UIViewAutoresizingFlexibleWidth; _sL.font = [UIFont boldSystemFontOfSize:18]; _sL.textColor = pal.text; [self.view addSubview:_sL];
    _c = [[XSFlappyCanvas alloc] initWithFrame:CGRectMake(16,topY+36,self.view.bounds.size.width-32,self.view.bounds.size.height-topY-64)]; _c.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    _c.backgroundColor = [pal.accent colorWithAlphaComponent:0.12]; _c.layer.cornerRadius = 22; _c.clipsToBounds = YES; _c.accent = pal.accent; [self.view addSubview:_c];
    _hL = [[UILabel alloc] initWithFrame:_c.bounds]; _hL.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; _hL.textAlignment = (NSTextAlignment)1; _hL.numberOfLines = 0; _hL.textColor = pal.text; _hL.font = [UIFont boldSystemFontOfSize:17]; [_c addSubview:_hL];
    [_c addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap)]];
    [self rst:NO]; _l = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)]; [_l addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}
- (void)viewWillDisappear:(BOOL)a { [super viewWillDisappear:a]; [_l invalidate]; _l = nil; }
- (void)cl { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)rst:(BOOL)s { _c.planeY=0.5f; _v=0; _c.pipeX=1.15f; _c.gapCenter=0.5f; _sc=0; _pa=NO; _ov=NO; _st=s; _lt=0; _sL.text=@"Счёт: 0"; _hL.text=s?@"":@"Коснитесь экрана, чтобы начать"; [_c setNeedsDisplay]; }
- (void)tap { if (_ov) { [self rst:YES]; _v=-0.62f; } else { _st=YES; _hL.text=@""; _v=-0.62f; } }
- (void)tick:(CADisplayLink *)l {
    if (!_st||_ov||_lt==0) { _lt = l.timestamp; return; }
    CGFloat dt = MIN(0.05f,(CGFloat)(l.timestamp-_lt)); _lt = l.timestamp; _v+=1.65f*dt; _c.planeY+=_v*dt; _c.pipeX-=0.42f*dt;
    if (!_pa && _c.pipeX<0.25f) { _sc++; _pa=YES; _sL.text=[NSString stringWithFormat:@"Счёт: %ld",(long)_sc]; }
    if (_c.pipeX<-0.16f) { _c.pipeX=1.12f; _c.gapCenter=0.32f+((CGFloat)arc4random_uniform(360)/1000.0f); _pa=NO; }
    if (_c.planeY<0.03f||_c.planeY>0.97f||(_c.pipeX<0.30f&&_c.pipeX+0.12f>0.20f&&(_c.planeY<_c.gapCenter-0.19f||_c.planeY>_c.gapCenter+0.19f))) { _ov=YES; _hL.text=[NSString stringWithFormat:@"Игра окончена\nСчёт: %ld\n\nНажмите снова",(long)_sc]; }
    [_c setNeedsDisplay];
}
@end