#import <UIKit/UIKit.h>

@interface XSThemePalette : NSObject
@property (nonatomic, assign) BOOL dark, glass, ios6;
@property (nonatomic, strong) UIColor *accent, *background, *card, *cardEmphasized, *navBar, *navTitle, *tabBarBg, *text, *subtext, *border, *separator, *bubbleIncoming, *bubbleOutgoing;
@end

XSThemePalette *XSCurrentPalette(UIView *view);
CGFloat XSTopSafeInset(UIViewController *vc);
CGFloat XSBottomSafeInset(UIViewController *vc);
void XSStyleCard(UIView *card, XSThemePalette *pal, BOOL emphasized, CGFloat radius);
void XSStyleButton(UIButton *btn, XSThemePalette *pal, BOOL primary);
void XSAttachPressAnimation(UIControl *control);
void XSSpringAnimate(NSTimeInterval duration, void (^animations)(void), void (^completion)(BOOL finished));
void XSApplyNavBarStyle(UINavigationBar *bar, XSThemePalette *pal);
void XSApplyWindowTheme(UIWindow *win, XSThemePalette *pal);
void XSShowAlert(UIViewController *vc, NSString *title, NSString *message);
void XSShowConfirm(UIViewController *vc, NSString *title, NSString *message, NSString *yesTitle, NSString *noTitle, void (^handler)(BOOL yes));
UIImage *XSGenerateQRImage(NSString *payload, CGFloat size);
UIImage *XSTabIconSend(void);
UIImage *XSTabIconChat(void);
UIImage *XSTabIconProfile(void);
UIImage *XSBadgeIconGitHub(void);
UIImage *XSBadgeIconTelegram(void);
UIImage *XSBadgeIconSite(void);

@interface XSQRScannerViewController : UIViewController
@property (nonatomic, copy) void (^onScanned)(NSString *payload);
@end

@interface XSFlappyGameViewController : UIViewController
@end