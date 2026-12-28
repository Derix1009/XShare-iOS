#import "AppDelegate.h"
#import "XSModels.h"
#import "XSUIHelpers.h"
#import "XSDiscovery.h"
#import "XSTransfer.h"
#import "XSSendViewController.h"
#import "XSChatViewController.h"
#import "XSProfileViewController.h"

@interface XSFloatingTabBarController : UITabBarController
@property (nonatomic, strong) UIView *pillBar, *activeBubble;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) NSMutableArray *tabButtons;
- (void)applyTheme;
@end

@implementation XSFloatingTabBarController
- (void)viewDidLoad {
    [super viewDidLoad]; _tabButtons = [NSMutableArray array];
    _pillBar = [[UIView alloc] init]; _pillBar.layer.cornerRadius = 30.0f; _pillBar.layer.borderWidth = 1.0f; _pillBar.clipsToBounds = YES;
    Class bCls = NSClassFromString(@"UIVisualEffectView"), eCls = NSClassFromString(@"UIBlurEffect");
    if (bCls && eCls) {
        _blurView = [[bCls alloc] initWithEffect:[eCls effectWithStyle:2]];
        _blurView.frame = _pillBar.bounds; _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [_pillBar addSubview:_blurView];
    }
    _activeBubble = [[UIView alloc] init]; _activeBubble.layer.cornerRadius = 24.0f; [_pillBar addSubview:_activeBubble];
    [self.view addSubview:_pillBar];

    NSArray *titles = @[@"Отправка", @"Чат", @"Профиль"], *icons = @[XSTabIconSend(), XSTabIconChat(), XSTabIconProfile()];
    for (NSUInteger i = 0; i < 3; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom]; b.tag = (NSInteger)i;
        UIImage *img = [icons[i] respondsToSelector:@selector(imageWithRenderingMode:)] ? [icons[i] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : icons[i];
        [b setImage:img forState:UIControlStateNormal]; [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:10.5f];
        [b addTarget:self action:@selector(pillTabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_pillBar addSubview:b]; [_tabButtons addObject:b];
    }
    [self applyTheme];
}
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; [self.view setNeedsLayout]; }
#endif
- (void)pillTabTapped:(UIButton *)s { self.selectedIndex = (NSUInteger)s.tag; [self updatePillAnimated:YES]; }
- (void)setSelectedIndex:(NSUInteger)idx { [super setSelectedIndex:idx]; [self updatePillAnimated:NO]; }
- (void)updatePillAnimated:(BOOL)anim {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    void (^w)(void) = ^{
        for (NSUInteger i = 0; i < _tabButtons.count; i++) {
            UIButton *b = _tabButtons[i]; BOOL sel = (i == self.selectedIndex);
            UIColor *col = sel ? pal.accent : pal.subtext; b.tintColor = col; [b setTitleColor:col forState:UIControlStateNormal];
            if (sel) _activeBubble.frame = CGRectInset(b.frame, 4, 4);
        }
    };
    if (anim && [XSAppSettings shared].animationsEnabled) [UIView animateWithDuration:0.22 animations:w]; else w();
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    XSThemePalette *pal = XSCurrentPalette(self.view); BOOL usePill = (pal.glass && !pal.ios6);
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    for (UIViewController *vc in self.viewControllers) {
        if ([vc respondsToSelector:@selector(setAdditionalSafeAreaInsets:)]) vc.additionalSafeAreaInsets = usePill ? UIEdgeInsetsMake(0, 0, 68.0f, 0) : UIEdgeInsetsZero;
    }
#endif
    self.tabBar.hidden = usePill; _pillBar.hidden = !usePill; if (!usePill) return;
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height, safeBot = 0.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([self.view respondsToSelector:@selector(safeAreaInsets)]) safeBot = self.view.safeAreaInsets.bottom;
#endif
    CGFloat pillW = MIN(380.0f, w - 28.0f), pillY = h - MAX(12.0f, safeBot + 4.0f) - 60.0f;
    _pillBar.frame = CGRectMake((w - pillW) / 2.0f, pillY, pillW, 60.0f);
    CGFloat bw = pillW / 3.0f;
    for (NSUInteger i = 0; i < _tabButtons.count; i++) {
        UIButton *b = _tabButtons[i]; b.frame = CGRectMake(i * bw, 0, bw, 60.0f);
        b.imageEdgeInsets = UIEdgeInsetsMake(-14, 0, 0, -48); b.titleEdgeInsets = UIEdgeInsetsMake(26, -24, 0, 0);
    }
    [self updatePillAnimated:NO];
}
- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    _pillBar.backgroundColor = pal.tabBarBg; _pillBar.layer.borderColor = pal.border.CGColor;
    _activeBubble.backgroundColor = [pal.accent colorWithAlphaComponent:pal.dark ? 0.20 : 0.12];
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