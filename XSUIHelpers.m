#import "XSUIHelpers.h"
#import "XSModels.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <QuartzCore/QuartzCore.h>

@implementation XSThemePalette @end

XSThemePalette *XSCurrentPalette(UIView *view) {
    XSAppSettings *s = [XSAppSettings shared];
    UITraitCollection *traits = [view respondsToSelector:@selector(traitCollection)] ? view.traitCollection : nil;
    BOOL dark = [s isDarkForTraitCollection:traits];
    BOOL glass = (s.visualStyle == XSVisualStyleLiquidGlass);
    UIColor *accent = [s currentAccentColor];

    XSThemePalette *p = [[XSThemePalette alloc] init];
    p.dark = dark;
    p.glass = glass;
    p.accent = accent;
    if (dark) {
        p.background = [UIColor blackColor];
        p.card = glass ? [UIColor colorWithWhite:0.11 alpha:0.86] : [UIColor colorWithWhite:0.09 alpha:1.0];
        p.cardEmphasized = [accent colorWithAlphaComponent:0.25];
        p.text = [UIColor whiteColor];
        p.subtext = [UIColor colorWithWhite:0.72 alpha:1.0];
        p.border = [UIColor colorWithWhite:1.0 alpha:glass ? 0.18 : 0.10];
    } else {
        p.background = glass ? [UIColor colorWithRed:0.94 green:0.95 blue:0.97 alpha:1.0] : [UIColor colorWithWhite:0.97 alpha:1.0];
        p.card = glass ? [UIColor colorWithWhite:1.0 alpha:0.82] : [UIColor whiteColor];
        p.cardEmphasized = [accent colorWithAlphaComponent:0.14];
        p.text = [UIColor colorWithWhite:0.08 alpha:1.0];
        p.subtext = [UIColor colorWithWhite:0.42 alpha:1.0];
        p.border = [UIColor colorWithWhite:0.0 alpha:glass ? 0.10 : 0.08];
    }
    return p;
}

void XSStyleCard(UIView *card, XSThemePalette *pal, BOOL emphasized, CGFloat radius) {
    card.backgroundColor = emphasized ? pal.cardEmphasized : pal.card;
    card.layer.cornerRadius = radius;
    card.layer.borderWidth = 1.0f;
    card.layer.borderColor = (emphasized ? [pal.accent colorWithAlphaComponent:0.35] : pal.border).CGColor;
    card.clipsToBounds = YES;
}

void XSStyleButton(UIButton *btn, XSThemePalette *pal, BOOL primary) {
    btn.layer.cornerRadius = 18.0f;
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:15.0f];
    if (primary) {
        btn.backgroundColor = pal.accent;
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        btn.layer.borderWidth = 0.0f;
    } else {
        btn.backgroundColor = pal.card;
        [btn setTitleColor:pal.text forState:UIControlStateNormal];
        btn.layer.borderWidth = 1.0f;
        btn.layer.borderColor = pal.border.CGColor;
    }
}

#pragma mark - iOS 5-27 Compatible Alerts

@interface XSLegacyAlertDelegate : NSObject <UIAlertViewDelegate>
@property (nonatomic, copy) void (^handler)(BOOL yes);
@end
@implementation XSLegacyAlertDelegate
static NSMutableArray *XSActiveAlertDelegates;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    BOOL yes = (buttonIndex != alertView.cancelButtonIndex);
    if (self.handler) self.handler(yes);
    [XSActiveAlertDelegates removeObject:self];
}
@end

void XSShowAlert(UIViewController *vc, NSString *title, NSString *message) {
    XSShowConfirm(vc, title, message, @"ОК", nil, nil);
}

void XSShowConfirm(UIViewController *vc, NSString *title, NSString *message, NSString *yesTitle, NSString *noTitle, void (^handler)(BOOL yes)) {
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls && vc) {
        id ac = [alertCls alertControllerWithTitle:title message:message preferredStyle:1];
        Class actionCls = NSClassFromString(@"UIAlertAction");
        if (noTitle.length > 0) {
            [ac addAction:[actionCls actionWithTitle:noTitle style:1 handler:^(id a) { if (handler) handler(NO); }]];
        }
        [ac addAction:[actionCls actionWithTitle:yesTitle ?: @"ОК" style:0 handler:^(id a) { if (handler) handler(YES); }]];
        [vc presentViewController:ac animated:YES completion:nil];
    } else {
        if (!XSActiveAlertDelegates) XSActiveAlertDelegates = [NSMutableArray array];
        XSLegacyAlertDelegate *del = [[XSLegacyAlertDelegate alloc] init];
        del.handler = handler;
        [XSActiveAlertDelegates addObject:del];
        UIAlertView *av = [[UIAlertView alloc] initWithTitle:title message:message delegate:del cancelButtonTitle:noTitle ?: yesTitle otherButtonTitles:(noTitle ? yesTitle : nil), nil];
        [av show];
    }
}

#pragma mark - QR & Tab Icons

UIImage *XSGenerateQRImage(NSString *payload, CGFloat size) {
    if (payload.length == 0) return nil;
    Class filterCls = NSClassFromString(@"CIFilter");
    if (!filterCls) return nil;
    CIFilter *filter = [filterCls filterWithName:@"CIQRCodeGenerator"];
    if (!filter) return nil;
    [filter setValue:[payload dataUsingEncoding:NSUTF8StringEncoding] forKey:@"inputMessage"];
    [filter setValue:@"M" forKey:@"inputCorrectionLevel"];
    CIImage *ciImg = [filter outputImage];
    if (!ciImg) return nil;

    CGRect extent = ciImg.extent;
    CGFloat scale = MAX(1.0f, floorf((float)(size / extent.size.width)));
    CGRect outRect = CGRectMake(0, 0, extent.size.width * scale, extent.size.height * scale);

    CIContext *ctx = [CIContext contextWithOptions:nil];
    CGImageRef cgImg = [ctx createCGImage:ciImg fromRect:extent];
    if (!cgImg) return nil;

    UIGraphicsBeginImageContextWithOptions(outRect.size, YES, 0.0f);
    CGContextRef g = UIGraphicsGetCurrentContext();
    CGContextSetInterpolationQuality(g, kCGInterpolationNone);
    CGContextTranslateCTM(g, 0, outRect.size.height);
    CGContextScaleCTM(g, 1.0f, -1.0f);
    CGContextDrawImage(g, outRect, cgImg);
    UIImage *res = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    CGImageRelease(cgImg);
    return res;
}

static UIImage *XSDrawIcon(void (^drawBlock)(void)) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(24, 24), NO, 0.0f);
    [[UIColor blackColor] setStroke];
    [[UIColor blackColor] setFill];
    drawBlock();
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

UIImage *XSTabIconSend(void) {
    return XSDrawIcon(^{
        UIBezierPath *p = [UIBezierPath bezierPath];
        [p moveToPoint:CGPointMake(3, 12)]; [p addLineToPoint:CGPointMake(21, 4)];
        [p addLineToPoint:CGPointMake(14, 20)]; [p addLineToPoint:CGPointMake(11, 13)];
        [p closePath]; p.lineWidth = 1.8f; [p stroke];
    });
}
UIImage *XSTabIconChat(void) {
    return XSDrawIcon(^{
        UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(3, 4, 18, 13) cornerRadius:4];
        p.lineWidth = 1.8f; [p stroke];
        UIBezierPath *t = [UIBezierPath bezierPath];
        [t moveToPoint:CGPointMake(7, 17)]; [t addLineToPoint:CGPointMake(6, 21)]; [t addLineToPoint:CGPointMake(11, 17)];
        t.lineWidth = 1.8f; [t stroke];
    });
}
UIImage *XSTabIconProfile(void) {
    return XSDrawIcon(^{
        UIBezierPath *head = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(8, 3, 8, 8)];
        head.lineWidth = 1.8f; [head stroke];
        UIBezierPath *body = [UIBezierPath bezierPath];
        [body moveToPoint:CGPointMake(4, 21)];
        [body addCurveToPoint:CGPointMake(20, 21) controlPoint1:CGPointMake(4, 14) controlPoint2:CGPointMake(20, 14)];
        body.lineWidth = 1.8f; [body stroke];
    });
}

#pragma mark - QR Scanner (AVFoundation on iOS 7+, Manual fallback on iOS 5-6)

@interface XSQRScannerViewController () <AVCaptureMetadataOutputObjectsDelegate>
@property (nonatomic, strong) AVCaptureSession *session;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *previewLayer;
@property (nonatomic, assign) BOOL handled;
@end

@implementation XSQRScannerViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Сканер QR-кода";
    self.view.backgroundColor = [UIColor blackColor];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть" style:UIBarButtonItemStylePlain target:self action:@selector(closeTapped)];

    Class metaCls = NSClassFromString(@"AVCaptureMetadataOutput");
    if (!metaCls) {
        [self showManualFallback:@"На iOS 5–6 камера для QR недоступна. Вставьте ссылку xshare://pair?... вручную или выберите устройство из списка рядом."];
        return;
    }

    AVCaptureDevice *cam = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    NSError *err = nil;
    AVCaptureDeviceInput *input = cam ? [AVCaptureDeviceInput deviceInputWithDevice:cam error:&err] : nil;
    if (!input) {
        [self showManualFallback:@"Нет доступа к камере. Вы можете вставить ссылку xshare://pair?... вручную."];
        return;
    }

    self.session = [[AVCaptureSession alloc] init];
    if ([self.session canAddInput:input]) [self.session addInput:input];

    AVCaptureMetadataOutput *out = [[metaCls alloc] init];
    if ([self.session canAddOutput:out]) {
        [self.session addOutput:out];
        [out setMetadataObjectsDelegate:self queue:dispatch_get_main_queue()];
        if ([out.availableMetadataObjectTypes containsObject:@"org.iso.QRCode"]) {
            out.metadataObjectTypes = @[@"org.iso.QRCode"];
        }
    }

    self.previewLayer = [AVCaptureVideoPreviewLayer layerWithSession:self.session];
    self.previewLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
    self.previewLayer.frame = self.view.bounds;
    [self.view.layer addSublayer:self.previewLayer];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(20, self.view.bounds.size.height - 90, self.view.bounds.size.width - 40, 44)];
    hint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    hint.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];
    hint.textColor = [UIColor whiteColor];
    hint.textAlignment = (NSTextAlignment)1;
    hint.font = [UIFont systemFontOfSize:14];
    hint.text = @"Наведите камеру на QR-код XShare";
    hint.layer.cornerRadius = 14; hint.clipsToBounds = YES;
    [self.view addSubview:hint];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self.session startRunning];
    });
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.previewLayer.frame = self.view.bounds;
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.session.isRunning) [self.session stopRunning];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)showManualFallback:(NSString *)msg {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 120, self.view.bounds.size.width - 48, 90)];
    lbl.numberOfLines = 0; lbl.textColor = [UIColor whiteColor]; lbl.textAlignment = (NSTextAlignment)1;
    lbl.text = msg;
    [self.view addSubview:lbl];
}

- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray *)metadataObjects fromConnection:(AVCaptureConnection *)connection {
    if (self.handled) return;
    for (id obj in metadataObjects) {
        if ([obj respondsToSelector:@selector(stringValue)]) {
            NSString *val = [obj performSelector:@selector(stringValue)];
            if (val.length > 0) {
                self.handled = YES;
                [self.session stopRunning];
                [self dismissViewControllerAnimated:YES completion:^{
                    if (self.onScanned) self.onScanned(val);
                }];
                break;
            }
        }
    }
}
@end

#pragma mark - Easter Egg: Flappy Paper Plane

@interface XSFlappyCanvas : UIView
@property (nonatomic, assign) CGFloat planeY, pipeX, gapCenter;
@property (nonatomic, strong) UIColor *accent;
@end
@implementation XSFlappyCanvas
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [self.accent setFill];
    CGFloat w = rect.size.width, h = rect.size.height;
    CGFloat px = self.pipeX * w, pw = w * 0.12f;
    CGFloat gt = (self.gapCenter - 0.19f) * h, gb = (self.gapCenter + 0.19f) * h;
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(px, 0, pw, MAX(0, gt)) cornerRadius:10] fill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(px, gb, pw, MAX(0, h - gb)) cornerRadius:10] fill];

    CGFloat x = w * 0.25f, y = self.planeY * h;
    UIBezierPath *plane = [UIBezierPath bezierPath];
    [plane moveToPoint:CGPointMake(x - 18, y - 9)];
    [plane addLineToPoint:CGPointMake(x + 20, y)];
    [plane addLineToPoint:CGPointMake(x - 18, y + 9)];
    [plane addLineToPoint:CGPointMake(x - 7, y)];
    [plane closePath];
    [plane fill];
    (void)ctx;
}
@end

@implementation XSFlappyGameViewController {
    XSFlappyCanvas *_canvas;
    UILabel *_scoreLabel, *_hintLabel;
    CADisplayLink *_link;
    CFTimeInterval _lastTs;
    CGFloat _vel;
    NSInteger _score;
    BOOL _started, _over, _passed;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.view.backgroundColor = pal.background;
    self.title = @"Полёт XShare";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть" style:UIBarButtonItemStylePlain target:self action:@selector(closeGame)];

    _scoreLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 74, self.view.bounds.size.width - 40, 30)];
    _scoreLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _scoreLabel.font = [UIFont boldSystemFontOfSize:18];
    _scoreLabel.textColor = pal.text;
    [self.view addSubview:_scoreLabel];

    _canvas = [[XSFlappyCanvas alloc] initWithFrame:CGRectMake(16, 112, self.view.bounds.size.width - 32, self.view.bounds.size.height - 140)];
    _canvas.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _canvas.backgroundColor = [pal.accent colorWithAlphaComponent:0.12];
    _canvas.layer.cornerRadius = 22; _canvas.clipsToBounds = YES;
    _canvas.accent = pal.accent;
    [self.view addSubview:_canvas];

    _hintLabel = [[UILabel alloc] initWithFrame:_canvas.bounds];
    _hintLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _hintLabel.textAlignment = (NSTextAlignment)1;
    _hintLabel.numberOfLines = 0;
    _hintLabel.textColor = pal.text;
    _hintLabel.font = [UIFont boldSystemFontOfSize:17];
    [_canvas addSubview:_hintLabel];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
    [_canvas addGestureRecognizer:tap];

    [self resetGame:NO];
    _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_link invalidate]; _link = nil;
}
- (void)closeGame { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)resetGame:(BOOL)autoStart {
    _canvas.planeY = 0.5f; _vel = 0; _canvas.pipeX = 1.15f; _canvas.gapCenter = 0.5f;
    _score = 0; _passed = NO; _over = NO; _started = autoStart; _lastTs = 0;
    _scoreLabel.text = @"Счёт: 0";
    _hintLabel.text = autoStart ? @"" : @"Коснитесь экрана, чтобы начать";
    [_canvas setNeedsDisplay];
}
- (void)handleTap {
    if (_over) { [self resetGame:YES]; _vel = -0.62f; }
    else { _started = YES; _hintLabel.text = @""; _vel = -0.62f; }
}
- (void)tick:(CADisplayLink *)link {
    if (!_started || _over) { _lastTs = link.timestamp; return; }
    if (_lastTs == 0) { _lastTs = link.timestamp; return; }
    CGFloat dt = MIN(0.05f, (CGFloat)(link.timestamp - _lastTs));
    _lastTs = link.timestamp;

    _vel += 1.65f * dt;
    _canvas.planeY += _vel * dt;
    _canvas.pipeX -= 0.42f * dt;

    if (!_passed && _canvas.pipeX < 0.25f) {
        _score++; _passed = YES;
        _scoreLabel.text = [NSString stringWithFormat:@"Счёт: %ld", (long)_score];
    }
    if (_canvas.pipeX < -0.16f) {
        _canvas.pipeX = 1.12f;
        _canvas.gapCenter = 0.32f + ((CGFloat)arc4random_uniform(360) / 1000.0f);
        _passed = NO;
    }
    BOOL hitPipe = (_canvas.pipeX < 0.30f && _canvas.pipeX + 0.12f > 0.20f) &&
                   (_canvas.planeY < _canvas.gapCenter - 0.19f || _canvas.planeY > _canvas.gapCenter + 0.19f);
    if (_canvas.planeY < 0.03f || _canvas.planeY > 0.97f || hitPipe) {
        _over = YES;
        _hintLabel.text = [NSString stringWithFormat:@"Игра окончена\nСчёт: %ld\n\nНажмите, чтобы сыграть снова", (long)_score];
    }
    [_canvas setNeedsDisplay];
}
@end