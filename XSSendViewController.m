#import "XSSendViewController.h"
#import "XSUIHelpers.h"
#import "XSTransfer.h"
#import <MobileCoreServices/MobileCoreServices.h>

@interface XSSendViewController () <UINavigationControllerDelegate, UIImagePickerControllerDelegate, UIDocumentPickerDelegate, UIActionSheetDelegate>
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UISegmentedControl *modeControl;
@property (nonatomic, strong) UIView *sendCard, *receiveCard, *progressCard;
@property (nonatomic, strong) UILabel *sendInfoLabel, *statusLabel, *recvTitleLabel, *recvMetaLabel, *nearbyCountLabel, *progTitleLabel, *progBytesLabel;
@property (nonatomic, strong) UIButton *pickFilesBtn, *copyQrBtn;
@property (nonatomic, strong) UIImageView *qrImageView;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) NSArray *selectedFiles;
@end

@implementation XSSendViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Отправка";
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:_scroll];

    _modeControl = [[UISegmentedControl alloc] initWithItems:@[@"Отправить", @"Получить"]];
    _modeControl.selectedSegmentIndex = 0;
    [_modeControl addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    [_scroll addSubview:_modeControl];

    _sendCard = [[UIView alloc] init];
    _sendInfoLabel = [[UILabel alloc] init];
    _sendInfoLabel.numberOfLines = 0;
    _sendInfoLabel.font = [UIFont systemFontOfSize:14];
    _sendInfoLabel.text = @"Выберите фото, видео, документы или файлы из папки XShare для передачи по локальной сети Wi-Fi.";
    [_sendCard addSubview:_sendInfoLabel];

    _pickFilesBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_pickFilesBtn setTitle:@"Выбрать файлы" forState:UIControlStateNormal];
    [_pickFilesBtn addTarget:self action:@selector(pickFilesTapped) forControlEvents:UIControlEventTouchUpInside];
    [_sendCard addSubview:_pickFilesBtn];

    _statusLabel = [[UILabel alloc] init];
    _statusLabel.numberOfLines = 0;
    _statusLabel.font = [UIFont systemFontOfSize:13];
    [_sendCard addSubview:_statusLabel];
    [_scroll addSubview:_sendCard];

    _receiveCard = [[UIView alloc] init];
    _recvTitleLabel = [[UILabel alloc] init];
    _recvTitleLabel.font = [UIFont boldSystemFontOfSize:16];
    _recvTitleLabel.textAlignment = (NSTextAlignment)1;
    _recvTitleLabel.text = @"Покажите QR-код отправителю";
    [_receiveCard addSubview:_recvTitleLabel];

    _qrImageView = [[UIImageView alloc] init];
    _qrImageView.contentMode = UIViewContentModeScaleAspectFit;
    _qrImageView.backgroundColor = [UIColor whiteColor];
    _qrImageView.layer.cornerRadius = 16;
    _qrImageView.clipsToBounds = YES;
    [_receiveCard addSubview:_qrImageView];

    _recvMetaLabel = [[UILabel alloc] init];
    _recvMetaLabel.numberOfLines = 0;
    _recvMetaLabel.font = [UIFont systemFontOfSize:13];
    _recvMetaLabel.textAlignment = (NSTextAlignment)1;
    [_receiveCard addSubview:_recvMetaLabel];

    _copyQrBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_copyQrBtn setTitle:@"Скопировать код подключения" forState:UIControlStateNormal];
    [_copyQrBtn addTarget:self action:@selector(copyQrPayload) forControlEvents:UIControlEventTouchUpInside];
    [_receiveCard addSubview:_copyQrBtn];

    _nearbyCountLabel = [[UILabel alloc] init];
    _nearbyCountLabel.font = [UIFont systemFontOfSize:12];
    _nearbyCountLabel.textAlignment = (NSTextAlignment)1;
    [_receiveCard addSubview:_nearbyCountLabel];
    [_scroll addSubview:_receiveCard];

    _progressCard = [[UIView alloc] init];
    _progTitleLabel = [[UILabel alloc] init];
    _progTitleLabel.font = [UIFont boldSystemFontOfSize:14];
    [_progressCard addSubview:_progTitleLabel];
    _progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    [_progressCard addSubview:_progressView];
    _progBytesLabel = [[UILabel alloc] init];
    _progBytesLabel.font = [UIFont systemFontOfSize:12];
    [_progressCard addSubview:_progBytesLabel];
    [_scroll addSubview:_progressCard];

    [self applyTheme];
    [self refreshData];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [self applyTheme];
}

- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.view.backgroundColor = pal.background;
    _modeControl.tintColor = pal.accent;
    XSStyleCard(_sendCard, pal, NO, 22);
    XSStyleCard(_receiveCard, pal, NO, 22);
    XSStyleCard(_progressCard, pal, YES, 20);
    XSStyleButton(_pickFilesBtn, pal, YES);
    XSStyleButton(_copyQrBtn, pal, NO);
    _sendInfoLabel.textColor = pal.text;
    _statusLabel.textColor = pal.subtext;
    _recvTitleLabel.textColor = pal.text;
    _recvMetaLabel.textColor = pal.subtext;
    _nearbyCountLabel.textColor = pal.subtext;
    _progTitleLabel.textColor = pal.text;
    _progBytesLabel.textColor = pal.subtext;
    _progressView.progressTintColor = pal.accent;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat topY = 16.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([self.view respondsToSelector:@selector(safeAreaInsets)]) {
        topY = MAX(16.0f, self.view.safeAreaInsets.top + 12.0f);
    }
#else
    if ([self respondsToSelector:@selector(topLayoutGuide)]) {
        topY = MAX(16.0f, self.topLayoutGuide.length + 12.0f);
    }
#endif
    if (self.navigationController && !self.navigationController.navigationBar.translucent) topY = 14.0f;

    CGFloat cw = w - 32.0f;
    _modeControl.frame = CGRectMake(16, topY, cw, 36);
    CGFloat y = topY + 52.0f;

    BOOL isRecv = (_modeControl.selectedSegmentIndex == 1);
    _sendCard.hidden = isRecv;
    _receiveCard.hidden = !isRecv;

    if (!isRecv) {
        _sendInfoLabel.frame = CGRectMake(16, 16, cw - 32, 54);
        _pickFilesBtn.frame = CGRectMake(16, 80, cw - 32, 48);
        CGFloat sh = _statusLabel.text.length > 0 ? 48 : 0;
        _statusLabel.frame = CGRectMake(16, 138, cw - 32, sh);
        _sendCard.frame = CGRectMake(16, y, cw, sh > 0 ? 198 : 146);
        y += _sendCard.frame.size.height + 16;
    } else {
        _recvTitleLabel.frame = CGRectMake(16, 16, cw - 32, 24);
        CGFloat qrSize = MIN(200.0f, cw - 60.0f);
        _qrImageView.frame = CGRectMake((cw - qrSize) / 2.0f, 52, qrSize, qrSize);
        _recvMetaLabel.frame = CGRectMake(16, 62 + qrSize, cw - 32, 38);
        _copyQrBtn.frame = CGRectMake(16, 108 + qrSize, cw - 32, 42);
        _nearbyCountLabel.frame = CGRectMake(16, 158 + qrSize, cw - 32, 20);
        _receiveCard.frame = CGRectMake(16, y, cw, 192 + qrSize);
        y += _receiveCard.frame.size.height + 16;
    }

    _progressCard.hidden = (self.transferProgress == nil);
    if (self.transferProgress) {
        _progressCard.frame = CGRectMake(16, y, cw, 92);
        _progTitleLabel.frame = CGRectMake(16, 12, cw - 32, 20);
        _progressView.frame = CGRectMake(16, 42, cw - 32, 8);
        _progBytesLabel.frame = CGRectMake(16, 58, cw - 32, 18);
        y += 108;
    }
    _scroll.contentSize = CGSizeMake(w, y + 80);
}

- (void)modeChanged {
    [self.view setNeedsLayout];
    [self refreshData];
}

- (void)refreshData {
    _statusLabel.text = self.transferStatus ?: @"";
    if (self.invitation) {
        UIImage *qr = XSGenerateQRImage([self.invitation toQrPayload], 200.0f);
        _qrImageView.image = qr;
        _qrImageView.hidden = (qr == nil);
        _recvMetaLabel.text = [NSString stringWithFormat:@"%@ · %@:%ld", self.invitation.deviceName, self.invitation.host, (long)self.invitation.port];
    } else {
        _qrImageView.hidden = YES;
        _recvMetaLabel.text = @"Подключитесь к Wi-Fi сети, чтобы принимать файлы";
    }
    _nearbyCountLabel.text = [NSString stringWithFormat:@"Устройств XShare рядом: %lu", (unsigned long)self.nearbyDevices.count];

    if (self.transferProgress) {
        _progTitleLabel.text = [NSString stringWithFormat:@"%@: %@", self.transferProgress.direction, self.transferProgress.currentFile];
        _progressView.progress = [self.transferProgress fraction];
        _progBytesLabel.text = [NSString stringWithFormat:@"%@ из %@ (%d%%)",
            XSFormatBytes(self.transferProgress.completedBytes),
            XSFormatBytes(self.transferProgress.totalBytes),
            (int)([self.transferProgress fraction] * 100)];
    }
    [self.view setNeedsLayout];
}

- (void)copyQrPayload {
    if (!self.invitation) return;
    [UIPasteboard generalPasteboard].string = [self.invitation toQrPayload];
    XSShowAlert(self, @"Скопировано", @"Ссылка подключения xshare:// скопирована в буфер обмена.");
}

- (void)pickFilesTapped {
    BOOL hasDocPicker = (NSClassFromString(@"UIDocumentPickerViewController") != nil);
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls) {
        id ac = [alertCls alertControllerWithTitle:@"Выберите источник" message:nil preferredStyle:0];
        Class actCls = NSClassFromString(@"UIAlertAction");
        if (hasDocPicker) {
            [ac addAction:[actCls actionWithTitle:@"Файлы (iCloud / На iPhone)" style:0 handler:^(id a) { [self openDocPicker]; }]];
        }
        [ac addAction:[actCls actionWithTitle:@"Фото и видео" style:0 handler:^(id a) { [self openPhotoPicker]; }]];
        [ac addAction:[actCls actionWithTitle:@"Из папки XShare" style:0 handler:^(id a) { [self openReceivedFolderPicker]; }]];
        [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:nil]];
        if ([ac respondsToSelector:@selector(popoverPresentationController)]) {
            UIPopoverPresentationController *pop = [ac popoverPresentationController];
            pop.sourceView = _pickFilesBtn; pop.sourceRect = _pickFilesBtn.bounds;
        }
        [self presentViewController:ac animated:YES completion:nil];
    } else {
        UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Выберите источник" delegate:self cancelButtonTitle:@"Отмена" destructiveButtonTitle:nil otherButtonTitles:@"Фото и видео", @"Из папки XShare", nil];
        [sheet showInView:self.view];
    }
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == 0) [self openPhotoPicker];
    else if (buttonIndex == 1) [self openReceivedFolderPicker];
}

- (void)openDocPicker {
    Class cls = NSClassFromString(@"UIDocumentPickerViewController");
    if (!cls) return;
    UIDocumentPickerViewController *dp = [[cls alloc] initWithDocumentTypes:@[(NSString *)kUTTypeItem] inMode:UIDocumentPickerModeImport];
    dp.delegate = self;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([dp respondsToSelector:@selector(setAllowsMultipleSelection:)]) dp.allowsMultipleSelection = YES;
#endif
    [self presentViewController:dp animated:YES completion:nil];
}

- (void)openPhotoPicker {
    if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) return;
    UIImagePickerController *ip = [[UIImagePickerController alloc] init];
    ip.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    ip.mediaTypes = [UIImagePickerController availableMediaTypesForSourceType:UIImagePickerControllerSourceTypePhotoLibrary];
    ip.delegate = self;
    [self presentViewController:ip animated:YES completion:nil];
}

- (void)openReceivedFolderPicker {
    NSString *dir = XSReceivedDirectoryPath();
    NSArray *items = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:dir error:nil];
    if (items.count == 0) {
        XSShowAlert(self, @"Папка XShare пуста", @"Сначала примите файлы или добавьте их через iTunes/Файлы.");
        return;
    }
    NSMutableArray *list = [NSMutableArray array];
    for (NSString *fn in items) {
        NSString *p = [dir stringByAppendingPathComponent:fn];
        NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:p error:nil];
        if (![attr[NSFileType] isEqualToString:NSFileTypeDirectory]) {
            XSOutgoingFile *of = [[XSOutgoingFile alloc] init];
            of.filePath = p; of.name = fn; of.sizeBytes = [attr[NSFileSize] longLongValue];
            [list addObject:of];
        }
    }
    [self handlePickedFiles:list];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray *)urls {
    [self processDocURLs:urls];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentAtURL:(NSURL *)url {
    if (url) [self processDocURLs:@[url]];
}
- (void)processDocURLs:(NSArray *)urls {
    NSMutableArray *list = [NSMutableArray array];
    for (NSURL *u in urls) {
        NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:u.path error:nil];
        XSOutgoingFile *of = [[XSOutgoingFile alloc] init];
        of.filePath = u.path; of.name = u.lastPathComponent; of.sizeBytes = [attr[NSFileSize] longLongValue];
        [list addObject:of];
    }
    [self handlePickedFiles:list];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    [picker dismissViewControllerAnimated:YES completion:^{
        NSURL *mediaUrl = info[UIImagePickerControllerMediaURL];
        if (mediaUrl) {
            NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:mediaUrl.path error:nil];
            XSOutgoingFile *of = [[XSOutgoingFile alloc] init];
            of.filePath = mediaUrl.path; of.name = mediaUrl.lastPathComponent; of.sizeBytes = [attr[NSFileSize] longLongValue];
            [self handlePickedFiles:@[of]];
            return;
        }
        UIImage *img = info[UIImagePickerControllerOriginalImage];
        if (img) {
            NSData *data = UIImageJPEGRepresentation(img, 0.92f);
            NSString *tmpName = [NSString stringWithFormat:@"IMG_%ld.jpg", (long)[[NSDate date] timeIntervalSince1970]];
            NSString *tmpPath = [NSTemporaryDirectory() stringByAppendingPathComponent:tmpName];
            [data writeToFile:tmpPath atomically:YES];
            XSOutgoingFile *of = [[XSOutgoingFile alloc] init];
            of.filePath = tmpPath; of.name = tmpName; of.sizeBytes = (int64_t)data.length;
            [self handlePickedFiles:@[of]];
        }
    }];
}

- (void)handlePickedFiles:(NSArray *)raw {
    XSAppSettings *s = [XSAppSettings shared];
    NSMutableArray *allowed = [NSMutableArray array];
    for (XSOutgoingFile *f in raw) {
        if (![s isExtensionBlocked:[f.name pathExtension]]) [allowed addObject:f];
    }
    if (allowed.count == 0) {
        XSShowAlert(self, @"Файлы отфильтрованы", @"Выбранные расширения отключены в расширенных настройках.");
        return;
    }
    self.selectedFiles = allowed;
    self.transferStatus = [NSString stringWithFormat:@"Выбрано файлов: %lu", (unsigned long)allowed.count];
    [self refreshData];
    [self showDevicePicker];
}

- (void)showDevicePicker {
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (alertCls) {
        id ac = [alertCls alertControllerWithTitle:@"Выберите получателя" message:[NSString stringWithFormat:@"Файлов: %lu", (unsigned long)self.selectedFiles.count] preferredStyle:1];
        Class actCls = NSClassFromString(@"UIAlertAction");
        [ac addAction:[actCls actionWithTitle:@"Сканировать QR-код" style:0 handler:^(id a) { [self openQrScanner]; }]];
        [ac addAction:[actCls actionWithTitle:@"Вставить ссылку xshare://" style:0 handler:^(id a) { [self promptManualPair]; }]];
        for (XSNearbyDevice *dev in self.nearbyDevices) {
            NSString *t = [NSString stringWithFormat:@"%@ (%@)", dev.name, dev.host];
            [ac addAction:[actCls actionWithTitle:t style:0 handler:^(id a) { [self sendSelectedToDevice:dev]; }]];
        }
        [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:nil]];
        [self presentViewController:ac animated:YES completion:nil];
    } else {
        if (self.nearbyDevices.count > 0) {
            XSNearbyDevice *dev = self.nearbyDevices.firstObject;
            XSShowConfirm(self, @"Отправить файл?", [NSString stringWithFormat:@"Устройство: %@ (%@)", dev.name, dev.host], @"Отправить", @"Отмена", ^(BOOL yes) {
                if (yes) [self sendSelectedToDevice:dev];
            });
        } else {
            XSShowAlert(self, @"Устройства не найдены", @"Убедитесь, что XShare открыт на другом устройстве в той же сети Wi-Fi.");
        }
    }
}

- (void)openQrScanner {
    XSQRScannerViewController *sc = [[XSQRScannerViewController alloc] init];
    sc.onScanned = ^(NSString *payload) {
        NSError *err = nil;
        XSPairingInvitation *inv = [XSPairingInvitation parsePayload:payload error:&err];
        if (!inv) {
            XSShowAlert(self, @"Ошибка QR-кода", err.localizedDescription);
            return;
        }
        [self sendSelectedToDevice:[inv toNearbyDevice]];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:sc];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)promptManualPair {
    Class alertCls = NSClassFromString(@"UIAlertController");
    if (!alertCls) return;
    id ac = [alertCls alertControllerWithTitle:@"Подключение по ссылке" message:@"Вставьте ссылку xshare://pair?..." preferredStyle:1];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"xshare://pair?..."; }];
    Class actCls = NSClassFromString(@"UIAlertAction");
    [ac addAction:[actCls actionWithTitle:@"Отмена" style:1 handler:nil]];
    [ac addAction:[actCls actionWithTitle:@"Отправить" style:0 handler:^(id a) {
        UITextField *tf = [[ac textFields] firstObject];
        NSError *err = nil;
        XSPairingInvitation *inv = [XSPairingInvitation parsePayload:tf.text error:&err];
        if (!inv) { XSShowAlert(self, @"Ошибка", err.localizedDescription); return; }
        [self sendSelectedToDevice:[inv toNearbyDevice]];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)sendSelectedToDevice:(XSNearbyDevice *)device {
    NSArray *files = self.selectedFiles;
    if (files.count == 0) return;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = nil;
        BOOL ok = [XSTransferServer sendFiles:files senderName:XSDeviceDisplayName() toDevice:device onProgress:^(XSTransferProgress *p) {
            self.transferProgress = p;
            [self refreshData];
        } error:&err];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.transferProgress = nil;
            self.transferStatus = ok ? [NSString stringWithFormat:@"Файлы отправлены: %@", device.name] : (err.localizedDescription ?: @"Ошибка отправки");
            [self refreshData];
            XSShowAlert(self, ok ? @"Готово" : @"Ошибка", self.transferStatus);
        });
    });
}
@end