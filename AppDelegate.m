#import "AppDelegate.h"
#import "XSModels.h"
#import "XSUIHelpers.h"
#import "XSDiscovery.h"
#import "XSTransfer.h"
#import "XSSendViewController.h"
#import "XSChatViewController.h"
#import "XSProfileViewController.h"

@interface XSFloatingTabBarController : UITabBarController <UITabBarControllerDelegate>
@property (nonatomic, strong) UIView *pillBar, *activeBubble, *pillShine;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) NSMutableArray *tabButtons, *tabIcons, *tabLabels;
- (void)applyTheme;
@end

@implementation XSFloatingTabBarController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.delegate = self;
    _tabButtons = [NSMutableArray array]; _tabIcons = [NSMutableArray array]; _tabLabels = [NSMutableArray array];

    _pillBar = [[UIView alloc] init]; _pillBar.layer.cornerRadius = 30.0f; _pillBar.layer.borderWidth = 1.0f; _pillBar.clipsToBounds = YES;
    Class bCls = NSClassFromString(@"UIVisualEffectView"), eCls = NSClassFromString(@"UIBlurEffect");
    if (bCls && eCls) {
        _blurView = [[bCls alloc] initWithEffect:[eCls effectWithStyle:2]];
        _blurView.frame = _pillBar.bounds; _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [_pillBar addSubview:_blurView];
    }
    _pillShine = [[UIView alloc] init]; _pillShine.userInteractionEnabled = NO; [_pillBar addSubview:_pillShine];
    _activeBubble = [[UIView alloc] init]; _activeBubble.layer.cornerRadius = 24.0f; _activeBubble.userInteractionEnabled = NO; [_pillBar addSubview:_activeBubble];
    [self.view addSubview:_pillBar];

    NSArray *titles = @[@"Отправка", @"Чат", @"Профиль"], *icons = @[XSTabIconSend(), XSTabIconChat(), XSTabIconProfile()];
    for (NSUInteger i = 0; i < 3; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom]; b.tag = (NSInteger)i;
        XSAttachPressAnimation(b);
        [b addTarget:self action:@selector(pillTabTapped:) forControlEvents:UIControlEventTouchUpInside];

        UIImageView *iv = [[UIImageView alloc] init];
        iv.contentMode = UIViewContentModeScaleAspectFit; iv.userInteractionEnabled = NO;
        iv.image = [icons[i] respondsToSelector:@selector(imageWithRenderingMode:)] ? [icons[i] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : icons[i];
        [b addSubview:iv]; [_tabIcons addObject:iv];

        UILabel *lbl = [[UILabel alloc] init];
        lbl.text = titles[i]; lbl.textAlignment = (NSTextAlignment)1; lbl.font = [UIFont systemFontOfSize:10.5f]; lbl.userInteractionEnabled = NO;
        [b addSubview:lbl]; [_tabLabels addObject:lbl];

        [_pillBar addSubview:b]; [_tabButtons addObject:b];
    }
    [self applyTheme];
}
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; [self.view setNeedsLayout]; }
#endif
- (BOOL)tabBarController:(UITabBarController *)tbc shouldSelectViewController:(UIViewController *)vc {
    if (![XSAppSettings shared].animationsEnabled || vc == self.selectedViewController) return YES;
    UIView *fromV = self.selectedViewController.view, *toV = vc.view;
    if (fromV && toV) [UIView transitionFromView:fromV toView:toV duration:0.20 options:UIViewAnimationOptionTransitionCrossDissolve | UIViewAnimationOptionAllowUserInteraction completion:nil];
    return YES;
}
- (void)pillTabTapped:(UIButton *)s {
    NSUInteger idx = (NSUInteger)s.tag;
    if (idx < self.viewControllers.count && idx != self.selectedIndex) {
        [self tabBarController:self shouldSelectViewController:self.viewControllers[idx]];
    }
    self.selectedIndex = idx;
    [self updatePillAnimated:YES bounceIndex:idx];
}
- (void)setSelectedIndex:(NSUInteger)idx { [super setSelectedIndex:idx]; [self updatePillAnimated:NO bounceIndex:NSNotFound]; }
- (void)updatePillAnimated:(BOOL)anim bounceIndex:(NSUInteger)bIdx {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    void (^w)(void) = ^{
        for (NSUInteger i = 0; i < _tabButtons.count; i++) {
            UIButton *b = _tabButtons[i]; UIImageView *iv = _tabIcons[i]; UILabel *lbl = _tabLabels[i];
            BOOL sel = (i == self.selectedIndex);
            UIColor *col = sel ? pal.accent : pal.subtext;
            iv.tintColor = col; lbl.textColor = col;
            lbl.font = sel ? [UIFont boldSystemFontOfSize:10.5f] : [UIFont systemFontOfSize:10.5f];
            iv.transform = sel ? CGAffineTransformMakeScale(1.10f, 1.10f) : CGAffineTransformIdentity;
            if (sel) _activeBubble.frame = CGRectInset(b.frame, 5, 5);
        }
    };
    if (anim && [XSAppSettings shared].animationsEnabled) {
        if (bIdx < _tabIcons.count) {
            UIImageView *iv = _tabIcons[bIdx];
            iv.transform = CGAffineTransformMakeScale(0.86f, 0.86f);
        }
        XSSpringAnimate(0.36, w, nil);
    } else {
        w();
    }
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    XSThemePalette *pal = XSCurrentPalette(self.view); BOOL usePill = (pal.glass && !pal.ios6);
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    for (UIViewController *vc in self.viewControllers) {
        if ([vc respondsToSelector:@selector(setAdditionalSafeAreaInsets:)]) vc.additionalSafeAreaInsets = usePill ? UIEdgeInsetsMake(0, 0, 72.0f, 0) : UIEdgeInsetsZero;
    }
#endif
    self.tabBar.hidden = usePill; _pillBar.hidden = !usePill; if (!usePill) return;
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height, safeBot = 0.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([self.view respondsToSelector:@selector(safeAreaInsets)]) safeBot = self.view.safeAreaInsets.bottom;
#endif
    CGFloat pillW = MIN(380.0f, w - 28.0f), pillY = h - MAX(12.0f, safeBot + 4.0f) - 60.0f;
    _pillBar.frame = CGRectMake((w - pillW) / 2.0f, pillY, pillW, 60.0f);
    _pillShine.frame = CGRectMake(24, 1, pillW - 48, 1);
    CGFloat bw = pillW / 3.0f;
    for (NSUInteger i = 0; i < _tabButtons.count; i++) {
        UIButton *b = _tabButtons[i]; b.frame = CGRectMake(i * bw, 0, bw, 60.0f);
        [_tabIcons[i] setFrame:CGRectMake((bw - 24.0f) / 2.0f, 9.0f, 24.0f, 24.0f)];
        [_tabLabels[i] setFrame:CGRectMake(2.0f, 36.0f, bw - 4.0f, 15.0f)];
    }
    [self updatePillAnimated:NO bounceIndex:NSNotFound];
}
- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    _pillBar.backgroundColor = _blurView ? [pal.tabBarBg colorWithAlphaComponent:(pal.dark ? 0.35f : 0.45f)] : pal.tabBarBg;
    _pillBar.layer.borderColor = pal.border.CGColor;
    _pillShine.backgroundColor = [UIColor colorWithWhite:1.0 alpha:(pal.dark ? 0.16f : 0.60f)];
    _activeBubble.backgroundColor = [pal.accent colorWithAlphaComponent:pal.dark ? 0.24f : 0.14f];
    if (_blurView) { Class eCls = NSClassFromString(@"UIBlurEffect"); if (eCls) _blurView.effect = [eCls effectWithStyle:(pal.dark ? 2 : 1)]; }
    self.tabBar.tintColor = pal.ios6 ? [UIColor colorWithRed:0.25 green:0.68 blue:1 alpha:1] : pal.accent;
    if ([self.tabBar respondsToSelector:@selector(setBarTintColor:)]) self.tabBar.barTintColor = pal.ios6 ? [UIColor colorWithWhite:0.08 alpha:1] : pal.navBar;
    if ([self.tabBar respondsToSelector:@selector(setBarStyle:)]) self.tabBar.barStyle = (pal.dark || pal.ios6) ? UIBarStyleBlack : UIBarStyleDefault;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    Class tCls = NSClassFromString(@"UITabBarAppearance");
    if (tCls && [self.tabBar respondsToSelector:@selector(setStandardAppearance:)]) {
        UITabBarAppearance *ap = [[tCls alloc] init]; [ap configureWithOpaqueBackground];
        ap.backgroundColor = pal.ios6 ? [UIColor colorWithWhite:0.08 alpha:1] : pal.navBar;
        self.tabBar.standardAppearance = ap;
        if ([self.tabBar respondsToSelector:@selector(setScrollEdgeAppearance:)]) self.tabBar.scrollEdgeAppearance = ap;
    }
#endif
    [self.view setNeedsLayout];
}
@end

@implementation AppDelegate {
    XSFloatingTabBarController *_tabs;
    XSSendViewController *_sendVC; XSChatViewController *_chatVC; XSProfileViewController *_profileVC;
    XSTransferServer *_server; XSDeviceDiscovery *_discovery;
}
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    _sendVC = [[XSSendViewController alloc] init];
    _chatVC = [[XSChatViewController alloc] init]; _chatVC.allMessages = [NSMutableArray array];
    _profileVC = [[XSProfileViewController alloc] init];
    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:_sendVC];
    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:_chatVC];
    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:_profileVC];
    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Отправка" image:XSTabIconSend() tag:0];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Чат" image:XSTabIconChat() tag:1];
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Профиль" image:XSTabIconProfile() tag:2];
    _tabs = [[XSFloatingTabBarController alloc] init]; _tabs.viewControllers = @[n1, n2, n3];
    self.window.rootViewController = _tabs; [self.window makeKeyAndVisible];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyChromeTheme) name:XSThemeDidChangeNotification object:nil];
    [self applyChromeTheme]; [self startNetworking];
    return YES;
}
- (void)applyChromeTheme {
    XSThemePalette *pal = XSCurrentPalette(_tabs.view);
    XSApplyWindowTheme(self.window, pal); [_tabs applyTheme];
    for (UINavigationController *nav in _tabs.viewControllers) XSApplyNavBarStyle(nav.navigationBar, pal);
}
- (void)startNetworking {
    _server = [[XSTransferServer alloc] init];
    _discovery = [[XSDeviceDiscovery alloc] initWithDeviceId:[XSAppSettings shared].deviceId];
    __weak typeof(self) weakSelf = self;
    _discovery.onDevicesChanged = ^(NSArray *devices) {
        __strong typeof(weakSelf) s = weakSelf; if (!s) return;
        s->_sendVC.nearbyDevices = devices; s->_chatVC.nearbyDevices = devices;
        [s->_sendVC refreshData]; [s->_chatVC refreshData];
    };
    _discovery.onError = ^(NSString *msg) { __strong typeof(weakSelf) s = weakSelf; if (s) XSShowAlert(s->_tabs, @"Сеть", msg); };
    _server.onIncomingChat = ^(XSChatMessage *msg) { __strong typeof(weakSelf) s = weakSelf; if (!s) return; [s->_chatVC.allMessages addObject:msg]; [s->_chatVC refreshData]; };
    _server.onProgress = ^(XSTransferProgress *p) { __strong typeof(weakSelf) s = weakSelf; if (!s) return; s->_sendVC.transferProgress = p; [s->_sendVC refreshData]; };
    _server.onComplete = ^(NSString *msg, BOOL ok) {
        __strong typeof(weakSelf) s = weakSelf; if (!s) return;
        s->_sendVC.transferProgress = nil; s->_sendVC.transferStatus = msg; [s->_sendVC refreshData];
        XSShowAlert(s->_tabs, ok ? @"Получено" : @"Передача", msg);
    };
    _server.onError = ^(NSString *msg) {
        __strong typeof(weakSelf) s = weakSelf; if (!s) return;
        s->_sendVC.transferProgress = nil; s->_sendVC.transferStatus = msg; [s->_sendVC refreshData];
        XSShowAlert(s->_tabs, @"Ошибка", msg);
    };
    _server.onIncomingTransfer = ^(XSIncomingTransfer *offer) {
        __strong typeof(weakSelf) s = weakSelf; if (!s) return;
        NSMutableString *list = [NSMutableString string];
        for (XSTransferFileInfo *f in offer.files) [list appendFormat:@"\n• %@ (%@)", f.name, XSFormatBytes(f.sizeBytes)];
        NSString *body = [NSString stringWithFormat:@"От: %@\nФайлов: %lu (%@)%@", offer.senderName, (unsigned long)offer.files.count, XSFormatBytes([offer totalBytes]), list];
        XSShowConfirm(s->_tabs, @"Входящая передача", body, @"Принять", @"Отклонить", ^(BOOL yes) { [s->_server respondToOffer:offer.transferId accepted:yes]; });
    };
    NSError *err = nil; XSPairingInvitation *inv = [_server startWithError:&err];
    if (inv) { _sendVC.invitation = inv; [_sendVC refreshData]; [_discovery startWithPort:inv.port token:inv.token]; }
    else { _sendVC.transferStatus = err.localizedDescription ?: @"Подключитесь к Wi-Fi"; [_sendVC refreshData]; }
}
@end