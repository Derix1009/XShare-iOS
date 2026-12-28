#import "XSChatViewController.h"
#import "XSUIHelpers.h"
#import "XSTransfer.h"

@interface XSChatBubbleCell : UITableViewCell
@property (nonatomic, strong) UIView *bubbleView;
@property (nonatomic, strong) UILabel *senderLabel, *msgLabel, *timeLabel;
- (void)configureWithMessage:(XSChatMessage *)m palette:(XSThemePalette *)pal width:(CGFloat)w;
+ (CGFloat)heightForMessage:(XSChatMessage *)m width:(CGFloat)w;
@end
@implementation XSChatBubbleCell
- (instancetype)initWithStyle:(UITableViewCellStyle)s reuseIdentifier:(NSString *)r {
    if (self = [super initWithStyle:s reuseIdentifier:r]) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _bubbleView = [[UIView alloc] init]; [self.contentView addSubview:_bubbleView];
        _senderLabel = [[UILabel alloc] init]; _senderLabel.font = [UIFont boldSystemFontOfSize:11.5f]; [_bubbleView addSubview:_senderLabel];
        _msgLabel = [[UILabel alloc] init]; _msgLabel.font = [UIFont systemFontOfSize:15.0f]; _msgLabel.numberOfLines = 0; [_bubbleView addSubview:_msgLabel];
        _timeLabel = [[UILabel alloc] init]; _timeLabel.font = [UIFont systemFontOfSize:10.5f]; _timeLabel.textAlignment = (NSTextAlignment)2; [_bubbleView addSubview:_timeLabel];
    }
    return self;
}
+ (CGFloat)heightForMessage:(XSChatMessage *)m width:(CGFloat)w {
    CGSize sz = [m.text sizeWithFont:[UIFont systemFontOfSize:15.0f] constrainedToSize:CGSizeMake(MIN(480.0f, w * 0.72f) - 24.0f, 9999) lineBreakMode:NSLineBreakByWordWrapping];
    return MAX(58.0f, sz.height + 46.0f);
}
- (void)configureWithMessage:(XSChatMessage *)m palette:(XSThemePalette *)pal width:(CGFloat)w {
    self.backgroundColor = pal.background; self.contentView.backgroundColor = pal.background;
    CGFloat maxBW = MIN(480.0f, w * 0.76f);
    CGSize sz = [m.text sizeWithFont:[UIFont systemFontOfSize:15.0f] constrainedToSize:CGSizeMake(maxBW - 24.0f, 9999) lineBreakMode:NSLineBreakByWordWrapping];
    CGSize sSz = [m.outgoing ? @"Вы" : m.peerName sizeWithFont:[UIFont boldSystemFontOfSize:11.5f]];
    CGFloat bw = MAX(105.0f, MIN(maxBW, MAX(sz.width, sSz.width) + 26.0f)), bh = sz.height + 38.0f;
    _bubbleView.frame = CGRectMake(m.outgoing ? (w - bw - 14.0f) : 14.0f, 4.0f, bw, bh);
    _bubbleView.layer.cornerRadius = pal.ios6 ? 12.0f : 18.0f;
    _bubbleView.backgroundColor = m.outgoing ? pal.bubbleOutgoing : pal.bubbleIncoming;
    _bubbleView.layer.borderWidth = m.outgoing ? 0.0f : 1.0f; _bubbleView.layer.borderColor = pal.border.CGColor;
    BOOL lightOut = (m.outgoing && !pal.ios6);
    _senderLabel.frame = CGRectMake(12,7,bw-24,15); _senderLabel.text = m.outgoing ? @"Вы" : m.peerName;
    _senderLabel.textColor = lightOut ? [UIColor colorWithWhite:1 alpha:0.82] : pal.accent;
    _msgLabel.frame = CGRectMake(12,23,bw-24,sz.height+2); _msgLabel.text = m.text; _msgLabel.textColor = lightOut ? [UIColor whiteColor] : pal.text;
    NSDateFormatter *df = [[NSDateFormatter alloc] init]; df.timeStyle = NSDateFormatterShortStyle;
    _timeLabel.frame = CGRectMake(12,bh-16,bw-24,13); _timeLabel.text = [df stringFromDate:m.timestamp ?: [NSDate date]];
    _timeLabel.textColor = lightOut ? [UIColor colorWithWhite:1 alpha:0.75] : pal.subtext;
}
@end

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
    [super viewDidLoad]; self.title = @"Чат";
    if ([self respondsToSelector:@selector(setAutomaticallyAdjustsScrollViewInsets:)]) self.automaticallyAdjustsScrollViewInsets = NO;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChanged:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(kbChanged:) name:UIKeyboardWillHideNotification object:nil];
    _peersScroll = [[UIScrollView alloc] init]; _peersScroll.showsHorizontalScrollIndicator = NO;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([_peersScroll respondsToSelector:@selector(setContentInsetAdjustmentBehavior:)]) _peersScroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
#endif
    [self.view addSubview:_peersScroll];
    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain]; _table.dataSource = self; _table.delegate = self; _table.separatorStyle = UITableViewCellSeparatorStyleNone; _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
    if ([_table respondsToSelector:@selector(setContentInsetAdjustmentBehavior:)]) _table.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
#endif
    [self.view addSubview:_table];
    _inputBar = [[UIView alloc] init]; _inputField = [[UITextField alloc] init]; _inputField.returnKeyType = UIReturnKeySend; _inputField.delegate = self; [_inputBar addSubview:_inputField];
    _sendBtn = [UIButton buttonWithType:UIButtonTypeCustom]; [_sendBtn setTitle:@"↑" forState:UIControlStateNormal]; [_sendBtn addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside]; [_inputBar addSubview:_sendBtn];
    [self.view addSubview:_inputBar]; [self applyTheme]; [self refreshData];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 110000
- (void)viewSafeAreaInsetsDidChange { [super viewSafeAreaInsetsDidChange]; [self.view setNeedsLayout]; }
#endif
- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.view.backgroundColor = pal.background; _peersScroll.backgroundColor = pal.background; _table.backgroundColor = pal.background;
    XSStyleCard(_inputBar, pal, NO, 24); _inputField.textColor = pal.text;
    _inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Сообщение..." attributes:@{NSForegroundColorAttributeName: pal.subtext}];
    XSStyleButton(_sendBtn, pal, YES); _sendBtn.layer.cornerRadius = 18;
    [self rebuildPeersBar]; [_table reloadData];
}
- (void)kbChanged:(NSNotification *)n { _keyboardHeight = [n.name isEqualToString:UIKeyboardWillHideNotification] ? 0 : [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue].size.height; [self.view setNeedsLayout]; }
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height, topY = XSTopSafeInset(self) + 6.0f, bot = MAX(XSBottomSafeInset(self), _keyboardHeight);
    CGFloat barW = MIN(660.0f, w - 24.0f), barX = (w - barW) / 2.0f;
    _peersScroll.frame = CGRectMake(0, topY, w, 46);
    _inputBar.frame = CGRectMake(barX, h - bot - 54, barW, 48);
    _inputField.frame = CGRectMake(16, 5, barW - 66, 38);
    _sendBtn.frame = CGRectMake(barW - 42, 6, 36, 36);
    _table.frame = CGRectMake(0, topY + 50, w, MAX(40, _inputBar.frame.origin.y - (topY + 54)));
}
- (void)rebuildPeersBar {
    for (UIView *v in _peersScroll.subviews) [v removeFromSuperview];
    XSThemePalette *pal = XSCurrentPalette(self.view); CGFloat x = 12;
    if (self.nearbyDevices.count == 0) {
        UILabel *e = [[UILabel alloc] initWithFrame:CGRectMake(14,6,300,34)]; e.font = [UIFont systemFontOfSize:13]; e.textColor = pal.subtext;
        e.text = @"Нет устройств XShare в локальной сети"; [_peersScroll addSubview:e]; _peersScroll.contentSize = CGSizeMake(320,46); return;
    }
    for (NSUInteger i = 0; i < self.nearbyDevices.count; i++) {
        XSNearbyDevice *d = self.nearbyDevices[i]; BOOL sel = [d.host isEqualToString:self.selectedHost];
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom]; b.tag = (NSInteger)i;
        [b setTitle:[NSString stringWithFormat:@"  ● %@", d.name] forState:UIControlStateNormal]; b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
        b.frame = CGRectMake(x,6,155,34); XSStyleCard(b, pal, sel, 17); [b setTitleColor:sel ? pal.accent : pal.text forState:UIControlStateNormal];
        [b addTarget:self action:@selector(peerTapped:) forControlEvents:UIControlEventTouchUpInside]; [_peersScroll addSubview:b]; x += 163;
    }
    _peersScroll.contentSize = CGSizeMake(x + 12, 46);
}
- (void)peerTapped:(UIButton *)s { if (s.tag < (NSInteger)self.nearbyDevices.count) { self.selectedHost = [self.nearbyDevices[s.tag] host]; [self rebuildPeersBar]; [_table reloadData]; } }
- (NSArray *)currentMessages { if (self.selectedHost.length == 0) return @[]; NSMutableArray *r = [NSMutableArray array]; for (XSChatMessage *m in self.allMessages) if ([m.peerHost isEqualToString:self.selectedHost]) [r addObject:m]; return r; }
- (void)refreshData {
    if (self.selectedHost.length == 0 && self.nearbyDevices.count > 0) self.selectedHost = [self.nearbyDevices.firstObject host];
    [self rebuildPeersBar]; [_table reloadData]; NSArray *cur = [self currentMessages];
    if (cur.count > 0) [_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:cur.count-1 inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:NO];
}
- (BOOL)textFieldShouldReturn:(UITextField *)tf { [self sendTapped]; return YES; }
- (void)sendTapped {
    XSNearbyDevice *t = nil; for (XSNearbyDevice *d in self.nearbyDevices) if ([d.host isEqualToString:self.selectedHost]) { t = d; break; }
    NSString *txt = [_inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]; if (!t || txt.length == 0) return;
    _sendBtn.enabled = NO;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *err = nil; BOOL ok = [XSTransferServer sendChatMessage:txt senderName:XSDeviceDisplayName() toDevice:t error:&err];
        dispatch_async(dispatch_get_main_queue(), ^{
            _sendBtn.enabled = YES;
            if (ok) { XSChatMessage *m = [[XSChatMessage alloc] init]; m.peerHost = t.host; m.peerName = t.name; m.text = txt; m.outgoing = YES; m.timestamp = [NSDate date]; [self.allMessages addObject:m]; _inputField.text = @""; [self refreshData]; }
            else XSShowAlert(self, @"Ошибка чата", err.localizedDescription ?: @"Не удалось отправить");
        });
    });
}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)[self currentMessages].count; }
- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip { return [XSChatBubbleCell heightForMessage:[self currentMessages][ip.row] width:tv.bounds.size.width]; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    XSChatBubbleCell *c = [tv dequeueReusableCellWithIdentifier:@"bubble"] ?: [[XSChatBubbleCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"bubble"];
    [c configureWithMessage:[self currentMessages][ip.row] palette:XSCurrentPalette(self.view) width:tv.bounds.size.width]; return c;
}
@end