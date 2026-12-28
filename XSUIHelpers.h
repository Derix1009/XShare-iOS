#import <UIKit/UIKit.h>

@interface XSThemePalette : NSObject
@property (nonatomic, assign) BOOL dark;
@property (nonatomic, assign) BOOL glass;
@property (nonatomic, strong) UIColor *accent;
@property (nonatomic, strong) UIColor *background;
@property (nonatomic, strong) UIColor *card;
@property (nonatomic, strong) UIColor *cardEmphasized;
@property (nonatomic, strong) UIColor *text;
@property (nonatomic, strong) UIColor *subtext;
@property (nonatomic, strong) UIColor *border;
@end

XSThemePalette *XSCurrentPalette(UIView *view);
void XSStyleCard(UIView *card, XSThemePalette *pal, BOOL emphasized, CGFloat radius);
void XSStyleButton(UIButton *btn, XSThemePalette *pal, BOOL primary);
void XSShowAlert(UIViewController *vc, NSString *title, NSString *message);
void XSShowConfirm(UIViewController *vc, NSString *title, NSString *message, NSString *yesTitle, NSString *noTitle, void (^handler)(BOOL yes));

UIImage *XSGenerateQRImage(NSString *payload, CGFloat size);
UIImage *XSTabIconSend(void);
UIImage *XSTabIconChat(void);
UIImage *XSTabIconProfile(void);

@interface XSQRScannerViewController : UIViewController
@property (nonatomic, copy) void (^onScanned)(NSString *payload);
@end

@interface XSFlappyGameViewController : UIViewController
@end