#import "AppDelegate.h"
#import "XSModels.h"
#import "XSUIHelpers.h"
#import "XSDiscovery.h"
#import "XSTransfer.h"
#import "XSSendViewController.h"
#import "XSChatViewController.h"
#import "XSProfileViewController.h"

@implementation AppDelegate {
    UITabBarController *_tabs;
    XSSendViewController *_sendVC;
    XSChatViewController *_chatVC;
    XSProfileViewController *_profileVC;
    XSTransferServer *_server;
    XSDeviceDiscovery *_discovery;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];

    _sendVC = [[XSSendViewController alloc] init];
    _chatVC = [[XSChatViewController alloc] init];
    _chatVC.allMessages = [NSMutableArray array];
    _profileVC = [[XSProfileViewController alloc] init];

    UINavigationController *n1 = [[UINavigationController alloc] initWithRootViewController:_sendVC];
    UINavigationController *n2 = [[UINavigationController alloc] initWithRootViewController:_chatVC];
    UINavigationController *n3 = [[UINavigationController alloc] initWithRootViewController:_profileVC];

    n1.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Отправка" image:XSTabIconSend() tag:0];
    n2.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Чат" image:XSTabIconChat() tag:1];
    n3.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Профиль" image:XSTabIconProfile() tag:2];

    _tabs = [[UITabBarController alloc] init];
    _tabs.viewControllers = @[n1, n2, n3];

    self.window.rootViewController = _tabs;
    [self.window makeKeyAndVisible];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyChromeTheme) name:XSThemeDidChangeNotification object:nil];
    [self applyChromeTheme];
    [self startNetworking];
    return YES;
}

- (void)applyChromeTheme {
    XSThemePalette *pal = XSCurrentPalette(_tabs.view);
    _tabs.tabBar.tintColor = pal.accent;
    if ([_tabs.tabBar respondsToSelector:@selector(setBarStyle:)]) {
        _tabs.tabBar.barStyle = pal.dark ? UIBarStyleBlack : UIBarStyleDefault;
    }
    for (UINavigationController *nav in _tabs.viewControllers) {
        nav.navigationBar.tintColor = pal.accent;
        if ([nav.navigationBar respondsToSelector:@selector(setBarStyle:)]) {
            nav.navigationBar.barStyle = pal.dark ? UIBarStyleBlack : UIBarStyleDefault;
        }
    }
}

- (void)startNetworking {
    _server = [[XSTransferServer alloc] init];
    _discovery = [[XSDeviceDiscovery alloc] initWithDeviceId:[XSAppSettings shared].deviceId];

    __weak typeof(self) weakSelf = self;
    _discovery.onDevicesChanged = ^(NSArray *devices) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s->_sendVC.nearbyDevices = devices;
        s->_chatVC.nearbyDevices = devices;
        [s->_sendVC refreshData];
        [s->_chatVC refreshData];
    };
    _discovery.onError = ^(NSString *msg) {
        __strong typeof(weakSelf) s = weakSelf;
        if (s) XSShowAlert(s->_tabs, @"Сеть", msg);
    };

    _server.onIncomingChat = ^(XSChatMessage *msg) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        [s->_chatVC.allMessages addObject:msg];
        [s->_chatVC refreshData];
    };
    _server.onProgress = ^(XSTransferProgress *p) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s->_sendVC.transferProgress = p;
        [s->_sendVC refreshData];
    };
    _server.onComplete = ^(NSString *msg, BOOL ok) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s->_sendVC.transferProgress = nil;
        s->_sendVC.transferStatus = msg;
        [s->_sendVC refreshData];
        XSShowAlert(s->_tabs, ok ? @"Получено" : @"Передача", msg);
    };
    _server.onError = ^(NSString *msg) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        s->_sendVC.transferProgress = nil;
        s->_sendVC.transferStatus = msg;
        [s->_sendVC refreshData];
        XSShowAlert(s->_tabs, @"Ошибка", msg);
    };
    _server.onIncomingTransfer = ^(XSIncomingTransfer *offer) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s) return;
        NSMutableString *list = [NSMutableString string];
        for (XSTransferFileInfo *f in offer.files) {
            [list appendFormat:@"\n• %@ (%@)", f.name, XSFormatBytes(f.sizeBytes)];
        }
        NSString *body = [NSString stringWithFormat:@"От: %@\nФайлов: %lu (%@)%@",
            offer.senderName, (unsigned long)offer.files.count, XSFormatBytes([offer totalBytes]), list];
        XSShowConfirm(s->_tabs, @"Входящая передача", body, @"Принять", @"Отклонить", ^(BOOL yes) {
            [s->_server respondToOffer:offer.transferId accepted:yes];
        });
    };

    NSError *err = nil;
    XSPairingInvitation *inv = [_server startWithError:&err];
    if (inv) {
        _sendVC.invitation = inv;
        [_sendVC refreshData];
        [_discovery startWithPort:inv.port token:inv.token];
    } else {
        _sendVC.transferStatus = err.localizedDescription ?: @"Подключитесь к Wi-Fi";
        [_sendVC refreshData];
    }
}

@end