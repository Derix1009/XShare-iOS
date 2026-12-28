#import "XSChatViewController.h"
#import "XSUIHelpers.h"
#import "XSTransfer.h"

@interface XSChatViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UIScrollView *peersScroll;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *sendBtn;
@property (nonatomic, copy) NSString *selectedHost;
@property (nonatomic, assign) CGFloat keyboardHeight;
@end

@implementation XSChatViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Чат";
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChanged:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChanged:) name:UIKeyboardWillHideNotification object:nil];

    _peersScroll = [[UIScrollView alloc] init];
    _peersScroll.showsHorizontalScrollIndicator = NO;
    [self.view addSubview:_peersScroll];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.dataSource = self;
    _table.delegate = self;
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.view addSubview:_table];

    _inputBar = [[UIView alloc] init];
    _inputField = [[UITextField alloc] init];
    _inputField.placeholder = @"Сообщение";
    _inputField.returnKeyType = UIReturnKeySend;
    _inputField.delegate = self;
    [_inputBar addSubview:_inputField];

    _sendBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_sendBtn setTitle:@"Отпр." forState:UIControlStateNormal];
    [_sendBtn addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [_inputBar addSubview:_sendBtn];
    [self.view addSubview:_inputBar];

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
    _table.backgroundColor = pal.background;
    _inputBar.backgroundColor = pal.card;
    _inputBar.layer.borderWidth = 1.0f;
    _inputBar.layer.borderColor = pal.border.CGColor;
    _inputField.textColor = pal.text;
    _inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Сообщение" attributes:@{NSForegroundColorAttributeName: pal.subtext}];
    XSStyleButton(_sendBtn, pal, YES);
    [self rebuildPeersBar];
    [_table reloadData];
}

- (void)kbChanged:(NSNotification *)n {
    CGRect endR = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    BOOL hiding = [n.name isEqualToString:UIKeyboardWillHideNotification];
    _keyboardHeight = hiding ? 0 : endR.size.height;
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    CGFloat topY = 8.0f, botInset = 0.0f;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([self.view respondsToSelector:@selector(safeAreaInsets)]) {
        topY = MAX(8.0f, self.view.safeAreaInsets.top + 4.0f);
        botInset = self.view.safeAreaInsets.bottom;
    }
#else
    if ([self respondsToSelector:@selector(topLayoutGuide)]) {
        topY = MAX(8.0f, self.topLayoutGuide.length + 4.0f);
    }
#endif
    if (self.navigationController && !self.navigationController.navigationBar.translucent) topY = 6.0f;
    CGFloat tabH = self.tabBarController ? self.tabBarController.tabBar.frame.size.height : 49.0f;
    CGFloat bottomSpace = MAX(tabH + botInset, _keyboardHeight);

    _peersScroll.frame = CGRectMake(0, topY, w, 46);
    _inputBar.frame = CGRectMake(10, h - bottomSpace - 56, w - 20, 50);
    _inputBar.layer.cornerRadius = 22;
    _inputField.frame = CGRectMake(14, 6, _inputBar.bounds.size.width - 94, 38);
    _sendBtn.frame = CGRectMake(_inputBar.bounds.size.width - 74, 7, 66, 36);
    _table.frame = CGRectMake(0, topY + 50, w, MAX(40, _inputBar.frame.origin.y - (topY + 54)));
}

- (void)rebuildPeersBar {
    for (UIView *v in _peersScroll.subviews) [v removeFromSuperview];
    XSThemePalette *pal = XSCurrentPalette(self.view);
    CGFloat x = 12;
    if (self.nearbyDevices.count == 0) {
        UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(14, 6, 300, 34)];
        empty.font = [UIFont systemFontOfSize:13];
        empty.textColor = pal.subtext;
        empty.text = @"Нет устройств XShare в локальной сети";
        [_peersScroll addSubview:empty];
        _peersScroll.contentSize = CGSizeMake(320, 46);
        return;
    }
    for (NSUInteger i = 0; i < self.nearbyDevices.count; i++) {
        XSNearbyDevice *d = self.nearbyDevices[i];
        BOOL sel = [d.host isEqualToString:self.selectedHost];
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.tag = (NSInteger)i;
        [b setTitle:d.name forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
        b.frame = CGRectMake(x, 6, 145, 34);
        XSStyleCard(b, pal, sel, 16);
        [b setTitleColor:pal.text forState:UIControlStateNormal];
        [b addTarget:self action:@selector(peerTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_peersScroll addSubview:b];
        x += 155;
    }
    _peersScroll.contentSize = CGSizeMake(x + 12, 46);
}

- (void)peerTapped:(UIButton *)sender {
    if (sender.tag < (NSInteger)self.nearbyDevices.count) {
        XSNearbyDevice *d = self.nearbyDevices[sender.tag];
        self.selectedHost = d.host;
        [self rebuildPeersBar];
        [_table reloadData];
    }
}

- (NSArray *)currentMessages {
    if (self.selectedHost.length == 0) return @[];
    NSMutableArray *res = [NSMutableArray array];
    for (XSChatMessage *m in self.allMessages) {
        if ([m.peerHost isEqualToString:self.selectedHost]) [res addObject:m];
    }
    return res;
}

- (void)refreshData {
    if (self.selectedHost.length == 0 && self.nearbyDevices.count > 0) {
        self.selectedHost = [self.nearbyDevices.firstObject host];
    }
    [self rebuildPeersBar];
    [_table reloadData];
    NSArray *cur = [self currentMessages];
    if (cur.count > 0) {
        [_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:cur.count - 1 inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:NO];
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField { [self sendTapped]; return YES; }

- (void)sendTapped {
    XSNearbyDevice *target = nil;
    for (XSNearbyDevice *d in self.nearbyDevices) {
        if ([d.host isEqualToString:self.selectedHost]) { target = d; break; }
    }
    NSString *text = [_inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!target || text.length == 0) return;

    _sendBtn.enabled = NO;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = nil;
        BOOL ok = [XSTransferServer sendChatMessage:text senderName:XSDeviceDisplayName() toDevice:target error:&err];
        dispatch_async(dispatch_get_main_queue(), ^{
            _sendBtn.enabled = YES;
            if (ok) {
                XSChatMessage *m = [[XSChatMessage alloc] init];
                m.peerHost = target.host; m.peerName = target.name; m.text = text;
                m.outgoing = YES; m.timestamp = [NSDate date];
                [self.allMessages addObject:m];
                _inputField.text = @"";
                [self refreshData];
            } else {
                XSShowAlert(self, @"Ошибка чата", err.localizedDescription ?: @"Не удалось отправить сообщение");
            }
        });
    });
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)sec {
    return (NSInteger)[self currentMessages].count;
}
- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    XSChatMessage *m = [self currentMessages][ip.row];
    CGSize sz = [m.text sizeWithFont:[UIFont systemFontOfSize:15] constrainedToSize:CGSizeMake(tv.bounds.size.width * 0.72f, 999) lineBreakMode:NSLineBreakByWordWrapping];
    return MAX(54.0f, sz.height + 36.0f);
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"msg"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"msg"];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    XSThemePalette *pal = XSCurrentPalette(self.view);
    XSChatMessage *m = [self currentMessages][ip.row];
    cell.backgroundColor = pal.background;
    cell.textLabel.numberOfLines = 0;
    cell.textLabel.font = [UIFont systemFontOfSize:15];
    cell.textLabel.text = m.text;
    cell.textLabel.textColor = pal.text;
    cell.textLabel.textAlignment = m.outgoing ? (NSTextAlignment)2 : (NSTextAlignment)0;
    cell.detailTextLabel.text = m.outgoing ? @"Вы" : m.peerName;
    cell.detailTextLabel.textColor = m.outgoing ? pal.accent : pal.subtext;
    cell.detailTextLabel.textAlignment = m.outgoing ? (NSTextAlignment)2 : (NSTextAlignment)0;
    return cell;
}
@end