#import "XSSendViewController.h"
#import "XSUIHelpers.h"
#import "XSTransfer.h"
#import "XSPhotoPicker.h"
#import <dlfcn.h>

@interface XSSendViewController () <UINavigationControllerDelegate, UIImagePickerControllerDelegate, UIDocumentPickerDelegate, UIActionSheetDelegate>
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UISegmentedControl *modeControl;
@property (nonatomic, strong) UIView *sendCard, *nearbyCard, *receiveCard, *progressCard;
@property (nonatomic, strong) UILabel *sendTitleLabel, *sendInfoLabel, *statusLabel, *nearbyHeaderLabel, *nearbyEmptyLabel, *recvTitleLabel, *recvMetaLabel, *recvHintLabel, *progTitleLabel, *progBytesLabel;
@property (nonatomic, strong) UIButton *pickFilesBtn, *scanQrBtn, *manualQrBtn, *qrCopyBtn;
@property (nonatomic, strong) UIImageView *qrImageView;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) NSMutableArray *nearbyButtons;
@property (nonatomic, strong) NSArray *selectedFiles;
@end

@implementation XSSendViewController
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"Отправка"; _nearbyButtons = [NSMutableArray array];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];
    if ([self respondsToSelector:@selector(setAutomaticallyAdjustsScrollViewInsets:)]) self.automaticallyAdjustsScrollViewInsets = NO;

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds]; _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([_scroll respondsToSelector:@selector(setContentInsetAdjustmentBehavior:)]) _scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
#endif
    [self.view addSubview:_scroll];
    _modeControl = [[UISegmentedControl alloc] initWithItems:@[@"Отправить", @"Получить"]]; _modeControl.selectedSegmentIndex = 0;
    [_modeControl addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged]; [_scroll addSubview:_modeControl];

    _sendCard = [[UIView alloc] init];
    _sendTitleLabel = [[UILabel alloc] init]; _sendTitleLabel.font = [UIFont boldSystemFontOfSize:17]; _sendTitleLabel.text = @"Поделитесь файлами"; [_sendCard addSubview:_sendTitleLabel];
    _sendInfoLabel = [[UILabel alloc] init]; _sendInfoLabel.numberOfLines = 0; _sendInfoLabel.font = [UIFont systemFontOfSize:13.5f]; _sendInfoLabel.text = @"Фото (до 10 за раз), видео, документы или файлы из папки XShare по локальной сети Wi-Fi."; [_sendCard addSubview:_sendInfoLabel];
    _pickFilesBtn = [UIButton buttonWithType:UIButtonTypeCustom]; [_pickFilesBtn setTitle:@"Выбрать файлы" forState:UIControlStateNormal]; [_pickFilesBtn addTarget:self action:@selector(pickFilesTapped) forControlEvents:UIControlEventTouchUpInside]; [_sendCard addSubview:_pickFilesBtn];
    _statusLabel = [[UILabel alloc] init]; _statusLabel.numberOfLines = 0; _statusLabel.font = [UIFont systemFontOfSize:12.5f]; [_sendCard addSubview:_statusLabel];
    [_scroll addSubview:_sendCard];

    _nearbyCard = [[UIView alloc] init];
    _nearbyHeaderLabel = [[UILabel alloc] init]; _nearbyHeaderLabel.font = [UIFont boldSystemFontOfSize:15]; _nearbyHeaderLabel.text = @"Устройства поблизости"; [_nearbyCard addSubview:_nearbyHeaderLabel];
    _nearbyEmptyLabel = [[UILabel alloc] init]; _nearbyEmptyLabel.numberOfLines = 0; _nearbyEmptyLabel.font = [UIFont systemFontOfSize:13]; _nearbyEmptyLabel.text = @"Откройте XShare на Android, Windows или другом iPhone/iPad в этой же сети Wi-Fi."; [_nearbyCard addSubview:_nearbyEmptyLabel];
    _scanQrBtn = [UIButton buttonWithType:UIButtonTypeCustom]; [_scanQrBtn setTitle:@"Сканер QR" forState:UIControlStateNormal]; [_scanQrBtn addTarget:self action:@selector(quickScanTapped) forControlEvents:UIControlEventTouchUpInside]; [_nearbyCard addSubview:_scanQrBtn];
    _manualQrBtn = [UIButton buttonWithType:UIButtonTypeCustom]; [_manualQrBtn setTitle:@"Вставить код" forState:UIControlStateNormal]; [_manualQrBtn addTarget:self action:@selector(quickManualTapped) forControlEvents:UIControlEventTouchUpInside]; [_nearbyCard addSubview:_manualQrBtn];
    [_scroll addSubview:_nearbyCard];

    _receiveCard = [[UIView alloc] init];
    _recvTitleLabel = [[UILabel alloc] init]; _recvTitleLabel.font = [UIFont boldSystemFontOfSize:17]; _recvTitleLabel.textAlignment = (NSTextAlignment)1; _recvTitleLabel.text = @"Готово к получению"; [_receiveCard addSubview:_recvTitleLabel];
    _qrImageView = [[UIImageView alloc] init]; _qrImageView.contentMode = UIViewContentModeScaleAspectFit; _qrImageView.backgroundColor = [UIColor whiteColor]; _qrImageView.layer.cornerRadius = 16; _qrImageView.clipsToBounds = YES; [_receiveCard addSubview:_qrImageView];
    _recvMetaLabel = [[UILabel alloc] init]; _recvMetaLabel.numberOfLines = 0; _recvMetaLabel.font = [UIFont boldSystemFontOfSize:13]; _recvMetaLabel.textAlignment = (NSTextAlignment)1; [_receiveCard addSubview:_recvMetaLabel];
    _recvHintLabel = [[UILabel alloc] init]; _recvHintLabel.numberOfLines = 0; _recvHintLabel.font = [UIFont systemFontOfSize:12.5f]; _recvHintLabel.textAlignment = (NSTextAlignment)1; _recvHintLabel.text = @"Отсканируйте QR-код на другом устройстве или выберите это устройство в списке рядом."; [_receiveCard addSubview:_recvHintLabel];
    _qrCopyBtn = [UIButton buttonWithType:UIButtonTypeCustom]; [_qrCopyBtn setTitle:@"Скопировать код подключения" forState:UIControlStateNormal]; [_qrCopyBtn addTarget:self action:@selector(copyQrPayload) forControlEvents:UIControlEventTouchUpInside]; [_receiveCard addSubview:_qrCopyBtn];
    [_scroll addSubview:_receiveCard];

    _progressCard = [[UIView alloc] init];
    _progTitleLabel = [[UILabel alloc] init]; _progTitleLabel.font = [UIFont boldSystemFontOfSize:14]; [_progressCard addSubview:_progTitleLabel];
    _progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault]; [_progressCard addSubview:_progressView];
    _progBytesLabel = [[UILabel alloc] init]; _progBytesLabel.font = [UIFont systemFontOfSize:12]; [_progressCard addSubview:_progBytesLabel];
    [_scroll addSubview:_progressCard];

    [self applyTheme]; [self refreshData];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; [self.view setNeedsLayout]; }
#endif
- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.view.backgroundColor = pal.background; _scroll.backgroundColor = pal.background; _modeControl.tintColor = pal.accent;
    [_modeControl setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateSelected];
    [_modeControl setTitleTextAttributes:@{NSForegroundColorAttributeName: pal.text} forState:UIControlStateNormal];
    if (!pal.ios6) {
        _modeControl.layer.cornerRadius = 14.0f; _modeControl.clipsToBounds = YES;
        _modeControl.layer.borderWidth = 1.0f; _modeControl.layer.borderColor = pal.border.CGColor;
    } else {
        _modeControl.layer.cornerRadius = 0.0f; _modeControl.layer.borderWidth = 0.0f;
    }
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    if ([_modeControl respondsToSelector:@selector(setSelectedSegmentTintColor:)]) _modeControl.selectedSegmentTintColor = pal.accent;
#endif
    XSStyleCard(_sendCard, pal, NO, 22); XSStyleCard(_nearbyCard, pal, NO, 22); XSStyleCard(_receiveCard, pal, NO, 22); XSStyleCard(_progressCard, pal, YES, 20);
    XSStyleButton(_pickFilesBtn, pal, YES); XSStyleButton(_scanQrBtn, pal, NO); XSStyleButton(_manualQrBtn, pal, NO); XSStyleButton(_qrCopyBtn, pal, NO);
    _sendTitleLabel.textColor = pal.text; _sendInfoLabel.textColor = pal.subtext; _statusLabel.textColor = pal.accent;
    _nearbyHeaderLabel.textColor = pal.text; _nearbyEmptyLabel.textColor = pal.subtext;
    _recvTitleLabel.textColor = pal.text; _recvMetaLabel.textColor = pal.accent; _recvHintLabel.textColor = pal.subtext;
    _progTitleLabel.textColor = pal.text; _progBytesLabel.textColor = pal.subtext; _progressView.progressTintColor = pal.accent;
    [self rebuildNearbyWithPalette:pal]; [self.view setNeedsLayout];
}
- (void)rebuildNearbyWithPalette:(XSThemePalette *)pal {
    for (UIView *v in _nearbyButtons) [v removeFromSuperview]; [_nearbyButtons removeAllObjects];
    for (NSUInteger i = 0; i < self.nearbyDevices.count; i++) {
        XSNearbyDevice *d = self.nearbyDevices[i];
        UIButton *row = [UIButton buttonWithType:UIButtonTypeCustom]; row.tag = (NSInteger)i;
        row.frame = CGRectMake(0, 0, 260, 48);
        [row addTarget:self action:@selector(nearbyRowTapped:) forControlEvents:UIControlEventTouchUpInside];
        XSStyleCard(row, pal, YES, 14); XSAttachPressAnimation(row);
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(12, 19.5f, 9, 9)];
        dot.backgroundColor = [UIColor colorWithRed:0.20 green:0.78 blue:0.35 alpha:1]; dot.layer.cornerRadius = 4.5f; dot.userInteractionEnabled = NO; [row addSubview:dot];
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(28, 6, 220, 18)];
        lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth; lbl.font = [UIFont boldSystemFontOfSize:14]; lbl.textColor = pal.text; lbl.text = d.name; lbl.userInteractionEnabled = NO; [row addSubview:lbl];
        UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(28, 25, 220, 16)];
        sub.autoresizingMask = UIViewAutoresizingFlexibleWidth; sub.font = [UIFont systemFontOfSize:11.5f]; sub.textColor = pal.subtext;
        sub.text = [NSString stringWithFormat:@"%@ · Нажмите для отправки", d.host]; sub.userInteractionEnabled = NO; [row addSubview:sub];
        [_nearbyCard addSubview:row]; [_nearbyButtons addObject:row];
    }
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, topY = XSTopSafeInset(self) + 12.0f, botY = XSBottomSafeInset(self);
    CGFloat cw = MIN(620.0f, w - 32.0f), cx = (w - cw) / 2.0f;
    _modeControl.frame = CGRectMake(cx, topY, cw, 34); CGFloat y = topY + 46.0f;
    BOOL isRecv = (_modeControl.selectedSegmentIndex == 1);
    _sendCard.hidden = isRecv; _nearbyCard.hidden = isRecv; _receiveCard.hidden = !isRecv;
    if (!isRecv) {
        _sendTitleLabel.frame = CGRectMake(16,14,cw-32,22); _sendInfoLabel.frame = CGRectMake(16,38,cw-32,36); _pickFilesBtn.frame = CGRectMake(16,80,cw-32,44);
        CGFloat sh = _statusLabel.text.length > 0 ? 32 : 0; _statusLabel.frame = CGRectMake(16,130,cw-32,sh);
        _sendCard.frame = CGRectMake(cx, y, cw, sh > 0 ? 168 : 136); y += _sendCard.frame.size.height + 12;
        _nearbyHeaderLabel.frame = CGRectMake(16,12,cw-32,20); CGFloat ny = 38.0f;
        if (_nearbyButtons.count == 0) { _nearbyEmptyLabel.hidden = NO; _nearbyEmptyLabel.frame = CGRectMake(16,ny,cw-32,36); ny += 42.0f; }
        else { _nearbyEmptyLabel.hidden = YES; for (UIButton *row in _nearbyButtons) { row.frame = CGRectMake(14,ny,cw-28,48); ny += 54.0f; } }
        CGFloat hw = (cw - 38.0f) / 2.0f; _scanQrBtn.frame = CGRectMake(14,ny+2,hw,38); _manualQrBtn.frame = CGRectMake(24+hw,ny+2,hw,38);
        _nearbyCard.frame = CGRectMake(cx, y, cw, ny + 52); y += _nearbyCard.frame.size.height + 12;
    } else {
        _recvTitleLabel.frame = CGRectMake(16,14,cw-32,22); CGFloat qrSize = MIN(210.0f, cw - 60.0f);
        _qrImageView.frame = CGRectMake((cw-qrSize)/2.0f,46,qrSize,qrSize); _recvMetaLabel.frame = CGRectMake(16,56+qrSize,cw-32,22);
        _recvHintLabel.frame = CGRectMake(16,82+qrSize,cw-32,36); _qrCopyBtn.frame = CGRectMake(16,124+qrSize,cw-32,42);
        _receiveCard.frame = CGRectMake(cx, y, cw, 180 + qrSize); y += _receiveCard.frame.size.height + 12;
    }
    _progressCard.hidden = (self.transferProgress == nil);
    if (self.transferProgress) {
        _progressCard.frame = CGRectMake(cx,y,cw,90); _progTitleLabel.frame = CGRectMake(16,12,cw-32,20);
        _progressView.frame = CGRectMake(16,40,cw-32,8); _progBytesLabel.frame = CGRectMake(16,56,cw-32,18); y += 102;
    }
    _scroll.contentSize = CGSizeMake(w, y + botY + 18);
}
- (void)modeChanged {
    BOOL isRecv = (_modeControl.selectedSegmentIndex == 1);
    (isRecv ? _receiveCard : _sendCard).alpha = 0.0f;
    [self.view setNeedsLayout]; [self.view layoutIfNeeded];
    XSSpringAnimate(0.32, ^{ _receiveCard.alpha = isRecv ? 1 : 0; _sendCard.alpha = isRecv ? 0 : 1; _nearbyCard.alpha = isRecv ? 0 : 1; }, nil);
    [self refreshData];
}
- (void)refreshData {
    _statusLabel.text = self.transferStatus ?: @"";
    if (self.invitation) {
        UIImage *qr = XSGenerateQRImage([self.invitation toQrPayload], 210.0f);
        _qrImageView.image = qr; _qrImageView.hidden = (qr == nil);
        _recvMetaLabel.text = [NSString stringWithFormat:@"%@ · %@:%ld", self.invitation.deviceName, self.invitation.host, (long)self.invitation.port];
    } else { _qrImageView.hidden = YES; _recvMetaLabel.text = @"Нет подключения к Wi-Fi"; }
    if (self.transferProgress) {
        _progTitleLabel.text = [NSString stringWithFormat:@"%@: %@", self.transferProgress.direction, self.transferProgress.currentFile];
        _progressView.progress = [self.transferProgress fraction];
        _progBytesLabel.text = [NSString stringWithFormat:@"%@ из %@ (%d%%)", XSFormatBytes(self.transferProgress.completedBytes), XSFormatBytes(self.transferProgress.totalBytes), (int)([self.transferProgress fraction]*100)];
    }
    [self rebuildNearbyWithPalette:XSCurrentPalette(self.view)]; [self.view setNeedsLayout];
}
- (void)nearbyRowTapped:(UIButton *)b { if (b.tag < (NSInteger)self.nearbyDevices.count) { if (self.selectedFiles.count > 0) [self sendSelectedToDevice:self.nearbyDevices[b.tag]]; else [self pickFilesTapped]; } }
- (void)quickScanTapped { if (self.selectedFiles.count == 0) { XSShowAlert(self, @"Сначала выберите файлы", @"Нажмите «Выбрать файлы», затем отсканируйте QR-код."); return; } [self openQrScanner]; }
- (void)quickManualTapped { if (self.selectedFiles.count == 0) { XSShowAlert(self, @"Сначала выберите файлы", @"Нажмите «Выбрать файлы», затем вставьте ссылку."); return; } [self promptManualPair]; }
- (void)copyQrPayload { if (!self.invitation) return; [UIPasteboard generalPasteboard].string = [self.invitation toQrPayload]; XSShowAlert(self, @"Скопировано", @"Ссылка xshare:// скопирована в буфер обмена."); }
- (void)pickFilesTapped {
    BOOL hasDoc = (NSClassFromString(@"UIDocumentPickerViewController") != nil);
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls) {
        id ac = [alertCls alertControllerWithTitle:@"Выберите файлы" message:nil preferredStyle:0]; Class actCls = NSClassFromString(@"UIAlertAction");
        [ac addAction:[actCls actionWithTitle:@"Фото и видео (до 10)" style:0 handler:^(id a) { [self openPhotoPicker]; }]];
        if (hasDoc) [ac addAction:[actCls actionWithTitle:@"Файлы (iCloud / На устройстве)" style:0 handler:^(id a) { [self openDocPicker]; }]];
        [ac addAction:[actCls actionWithTitle:@"Из папки XShare" style:0 handler:^(id a) { [self openReceivedFolderPicker]; }]];
        [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:^(id a) {}]];
        if ([ac respondsToSelector:@selector(popoverPresentationController)]) { UIPopoverPresentationController *pop = [ac popoverPresentationController]; pop.sourceView = _pickFilesBtn; pop.sourceRect = _pickFilesBtn.bounds; }
        [self presentViewController:ac animated:YES completion:nil];
    } else {
        [[[UIActionSheet alloc] initWithTitle:@"Выберите источник" delegate:self cancelButtonTitle:@"Отмена" destructiveButtonTitle:nil otherButtonTitles:@"Фото и видео", @"Из папки XShare", nil] showInView:self.view];
    }
}
- (void)actionSheet:(UIActionSheet *)s clickedButtonAtIndex:(NSInteger)i { if (i == 0) [self openPhotoPicker]; else if (i == 1) [self openReceivedFolderPicker]; }
- (void)openDocPicker {
    Class cls = NSClassFromString(@"UIDocumentPickerViewController"); if (!cls) return;
    UIDocumentPickerViewController *dp = [[cls alloc] initWithDocumentTypes:@[@"public.item"] inMode:UIDocumentPickerModeImport]; dp.delegate = self;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([dp respondsToSelector:@selector(setAllowsMultipleSelection:)]) dp.allowsMultipleSelection = YES;
#endif
    [self presentViewController:dp animated:YES completion:nil];
}
- (void)openPhotoPicker {
    dlopen("/System/Library/Frameworks/Photos.framework/Photos", RTLD_LAZY);
    if (NSClassFromString(@"PHPhotoLibrary")) {
        XSMultiPhotoPickerVC *mp = [[XSMultiPhotoPickerVC alloc] init];
        mp.maxSelection = 10;
        __weak typeof(self) ws = self;
        mp.onPickedFiles = ^(NSArray *files) { [ws handlePickedFiles:files]; };
        [self presentViewController:[[UINavigationController alloc] initWithRootViewController:mp] animated:YES completion:nil];
        return;
    }
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) return;
    UIImagePickerController *ip = [[UIImagePickerController alloc] init]; ip.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    ip.mediaTypes = [UIImagePickerController availableMediaTypesForSourceType:UIImagePickerControllerSourceTypePhotoLibrary]; ip.delegate = self;
    [self presentViewController:ip animated:YES completion:nil];
}
- (void)openReceivedFolderPicker {
    NSString *dir = XSReceivedDirectoryPath(); NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil];
    if (items.count == 0) { XSShowAlert(self, @"Папка XShare пуста", @"Сначала примите файлы или добавьте их через Файлы."); return; }
    NSMutableArray *l = [NSMutableArray array];
    for (NSString *fn in items) {
        NSString *p = [dir stringByAppendingPathComponent:fn]; NSDictionary *a = [[NSFileManager defaultManager] attributesOfItemAtPath:p error:nil];
        if (![a[NSFileType] isEqualToString:NSFileTypeDirectory]) { XSOutgoingFile *o = [[XSOutgoingFile alloc] init]; o.filePath = p; o.name = fn; o.sizeBytes = [a[NSFileSize] longLongValue]; [l addObject:o]; }
    }
    [self handlePickedFiles:l];
}
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentsAtURLs:(NSArray *)urls { [self processDocURLs:urls]; }
- (void)documentPicker:(UIDocumentPickerViewController *)c didPickDocumentAtURL:(NSURL *)url { if (url) [self processDocURLs:@[url]]; }
- (void)processDocURLs:(NSArray *)urls {
    NSMutableArray *l = [NSMutableArray array];
    for (NSURL *u in urls) { NSDictionary *a = [[NSFileManager defaultManager] attributesOfItemAtPath:u.path error:nil]; XSOutgoingFile *o = [[XSOutgoingFile alloc] init]; o.filePath = u.path; o.name = u.lastPathComponent; o.sizeBytes = [a[NSFileSize] longLongValue]; [l addObject:o]; }
    [self handlePickedFiles:l];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    [picker dismissViewControllerAnimated:YES completion:^{
        NSURL *mu = info[UIImagePickerControllerMediaURL];
        if (mu) { NSDictionary *a = [[NSFileManager defaultManager] attributesOfItemAtPath:mu.path error:nil]; XSOutgoingFile *o = [[XSOutgoingFile alloc] init]; o.filePath = mu.path; o.name = mu.lastPathComponent; o.sizeBytes = [a[NSFileSize] longLongValue]; [self handlePickedFiles:@[o]]; return; }
        UIImage *img = info[UIImagePickerControllerOriginalImage];
        if (img) {
            NSData *d = UIImageJPEGRepresentation(img, 0.92f); NSString *n = [NSString stringWithFormat:@"IMG_%ld.jpg", (long)[[NSDate date] timeIntervalSince1970]];
            NSString *p = [NSTemporaryDirectory() stringByAppendingPathComponent:n]; [d writeToFile:p atomically:YES];
            XSOutgoingFile *o = [[XSOutgoingFile alloc] init]; o.filePath = p; o.name = n; o.sizeBytes = (int64_t)d.length; [self handlePickedFiles:@[o]];
        }
    }];
}
- (void)handlePickedFiles:(NSArray *)raw {
    XSAppSettings *s = [XSAppSettings shared]; NSMutableArray *ok = [NSMutableArray array];
    for (XSOutgoingFile *f in raw) if (![s isExtensionBlocked:[f.name pathExtension]]) [ok addObject:f];
    if (ok.count == 0) { XSShowAlert(self, @"Файлы отфильтрованы", @"Выбранные расширения отключены в настройках."); return; }
    self.selectedFiles = ok; self.transferStatus = [NSString stringWithFormat:@"Готово к отправке: %lu файл(ов)", (unsigned long)ok.count];
    [self refreshData]; [self showDevicePicker];
}
- (void)showDevicePicker {
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls) {
        id ac = [alertCls alertControllerWithTitle:@"Выберите получателя" message:[NSString stringWithFormat:@"Файлов: %lu", (unsigned long)self.selectedFiles.count] preferredStyle:1];
        Class actCls = NSClassFromString(@"UIAlertAction");
        [ac addAction:[actCls actionWithTitle:@"Сканировать QR-код" style:0 handler:^(id a) { [self openQrScanner]; }]];
        [ac addAction:[actCls actionWithTitle:@"Вставить ссылку xshare://" style:0 handler:^(id a) { [self promptManualPair]; }]];
        for (XSNearbyDevice *dev in self.nearbyDevices) [ac addAction:[actCls actionWithTitle:[NSString stringWithFormat:@"%@ (%@)", dev.name, dev.host] style:0 handler:^(id a) { [self sendSelectedToDevice:dev]; }]];
        [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:^(id a) {}]];
        [self presentViewController:ac animated:YES completion:nil];
    } else if (self.nearbyDevices.count > 0) {
        XSNearbyDevice *d = self.nearbyDevices.firstObject;
        XSShowConfirm(self, @"Отправить?", [NSString stringWithFormat:@"%@ (%@)", d.name, d.host], @"Отправить", @"Отмена", ^(BOOL y) { if (y) [self sendSelectedToDevice:d]; });
    }
}
- (void)openQrScanner {
    XSQRScannerViewController *sc = [[XSQRScannerViewController alloc] init];
    sc.onScanned = ^(NSString *pl) { NSError *e = nil; XSPairingInvitation *inv = [XSPairingInvitation parsePayload:pl error:&e]; if (!inv) { XSShowAlert(self, @"Ошибка QR", e.localizedDescription); return; } [self sendSelectedToDevice:[inv toNearbyDevice]]; };
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:sc] animated:YES completion:nil];
}
- (void)promptManualPair {
    Class alertCls = NSClassFromString(@"UIAlertController"); if (!alertCls) return;
    id ac = [alertCls alertControllerWithTitle:@"Подключение" message:@"Вставьте xshare://pair?..." preferredStyle:1];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"xshare://pair?..."; }];
    Class actCls = NSClassFromString(@"UIAlertAction");
    [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:^(id a) {}]];
    [ac addAction:[actCls actionWithTitle:@"Отправить" style:0 handler:^(id a) {
        NSError *e = nil; XSPairingInvitation *inv = [XSPairingInvitation parsePayload:[[ac textFields] firstObject].text error:&e];
        if (!inv) { XSShowAlert(self, @"Ошибка", e.localizedDescription); return; } [self sendSelectedToDevice:[inv toNearbyDevice]];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)sendSelectedToDevice:(XSNearbyDevice *)device {
    NSArray *files = self.selectedFiles; if (files.count == 0) return;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = nil;
        BOOL ok = [XSTransferServer sendFiles:files senderName:XSDeviceDisplayName() toDevice:device onProgress:^(XSTransferProgress *p) { self.transferProgress = p; [self refreshData]; } error:&err];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.transferProgress = nil;
            self.transferStatus = ok ? [NSString stringWithFormat:@"Файлы отправлены: %@", device.name] : (err.localizedDescription ?: @"Ошибка отправки");
            if (ok) self.selectedFiles = @[];
            [self refreshData]; XSShowAlert(self, ok ? @"Готово" : @"Ошибка", self.transferStatus);
        });
    });
}
@end