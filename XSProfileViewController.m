#import "XSProfileViewController.h"
#import "XSModels.h"
#import "XSUIHelpers.h"

static NSString *XSAppVersionText(void) {
#ifdef XSHARE_LEGACY
    return @"1.0.0-arm7";
#else
    return @"1.0.0-arm64";
#endif
}
static void XSStyleGroupedTable(UITableView *tv, XSThemePalette *pal) {
    tv.backgroundColor = pal.background; tv.backgroundView = nil; tv.separatorColor = pal.separator;
}
static UIImage *XSRoundedLogo(UIImage *src, CGFloat sz) {
    if (!src) return nil;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(sz, sz), NO, 0.0f);
    [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, sz, sz) cornerRadius:10.0f] addClip];
    [src drawInRect:CGRectMake(-2, -2, sz + 4, sz + 4)];
    UIImage *res = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return res;
}

@interface XSReceivedFilesVC : UITableViewController
@end
@implementation XSReceivedFilesVC { NSArray *_files; }
- (void)viewDidLoad { [super viewDidLoad]; self.title = @"Файлы XShare"; [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil]; [self applyTheme]; _files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:XSReceivedDirectoryPath() error:nil] ?: @[]; }
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
- (void)applyTheme { XSStyleGroupedTable(self.tableView, XSCurrentPalette(self.view)); [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)_files.count; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"f"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"f"];
    XSThemePalette *pal = XSCurrentPalette(self.view); c.backgroundColor = pal.card; c.textLabel.textColor = pal.text; c.detailTextLabel.textColor = pal.subtext;
    NSString *name = _files[ip.row]; NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:[XSReceivedDirectoryPath() stringByAppendingPathComponent:name] error:nil];
    c.textLabel.text = name; c.detailTextLabel.text = XSFormatBytes([attr[NSFileSize] longLongValue]); return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSURL *url = [NSURL fileURLWithPath:[XSReceivedDirectoryPath() stringByAppendingPathComponent:_files[ip.row]]];
    Class actCls = NSClassFromString(@"UIActivityViewController");
    if (actCls) {
        UIViewController *avc = [[actCls alloc] initWithActivityItems:@[url] applicationActivities:nil];
        if ([avc respondsToSelector:@selector(popoverPresentationController)]) {
            UIPopoverPresentationController *pop = [avc popoverPresentationController];
            pop.sourceView = tv; pop.sourceRect = [tv rectForRowAtIndexPath:ip];
        }
        [self presentViewController:avc animated:YES completion:nil];
    } else XSShowAlert(self, _files[ip.row], url.path);
}
- (void)tableView:(UITableView *)tv commitEditingStyle:(UITableViewCellEditingStyle)st forRowAtIndexPath:(NSIndexPath *)ip {
    if (st == UITableViewCellEditingStyleDelete) {
        [[NSFileManager defaultManager] removeItemAtPath:[XSReceivedDirectoryPath() stringByAppendingPathComponent:_files[ip.row]] error:nil];
        _files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:XSReceivedDirectoryPath() error:nil] ?: @[]; [tv reloadData];
    }
}
@end

@interface XSSettingsDetailVC : UITableViewController
@property (nonatomic, assign) NSInteger mode;
@end
@implementation XSSettingsDetailVC
- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @[@"Тема", @"Стиль приложения", @"Акцентный цвет", @"Фильтр форматов", @"Оптимизация"][self.mode];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil]; [self applyTheme];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
- (void)applyTheme { XSStyleGroupedTable(self.tableView, XSCurrentPalette(self.view)); [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    if (self.mode == 0 || self.mode == 1) return 3;
    if (self.mode == 4) return 1;
    return self.mode == 2 ? (NSInteger)[XSAppSettings accentNames].count : (NSInteger)[XSAppSettings blockedExtensions].count;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"d"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"d"];
    XSThemePalette *pal = XSCurrentPalette(self.view); XSAppSettings *s = [XSAppSettings shared];
    c.backgroundColor = pal.card; c.textLabel.textColor = pal.text; c.tintColor = pal.accent; c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryNone;
    if (self.mode == 0) { c.textLabel.text = @[@"Как на устройстве", @"Светлая", @"Тёмная"][ip.row]; if ((NSInteger)s.themeMode == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark; }
    else if (self.mode == 1) { c.textLabel.text = @[@"Классический", @"Liquid Glass (плавающий)", @"iOS 6 (Классика)"][ip.row]; if ((NSInteger)s.visualStyle == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark; }
    else if (self.mode == 2) { c.textLabel.text = [XSAppSettings accentNames][ip.row]; c.textLabel.textColor = [XSAppSettings accentColors][ip.row]; if (s.accentIndex == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark; }
    else if (self.mode == 4) {
        c.textLabel.text = @"Плавные анимации Liquid Glass";
        UISwitch *sw = [[UISwitch alloc] init]; sw.on = s.animationsEnabled;
        if ([sw respondsToSelector:@selector(setOnTintColor:)]) sw.onTintColor = pal.accent;
        [sw addTarget:self action:@selector(animToggled:) forControlEvents:UIControlEventValueChanged]; c.accessoryView = sw;
    } else {
        NSString *ext = [XSAppSettings blockedExtensions][ip.row]; c.textLabel.text = [NSString stringWithFormat:@"Отключить передачу %@", ext];
        UISwitch *sw = [[UISwitch alloc] init]; sw.tag = ip.row; sw.on = [s isExtensionBlocked:ext];
        if ([sw respondsToSelector:@selector(setOnTintColor:)]) sw.onTintColor = pal.accent;
        [sw addTarget:self action:@selector(extToggled:) forControlEvents:UIControlEventValueChanged]; c.accessoryView = sw;
    }
    return c;
}
- (void)animToggled:(UISwitch *)sw { [XSAppSettings shared].animationsEnabled = sw.on; }
- (void)extToggled:(UISwitch *)sw { [[XSAppSettings shared] setExtension:[XSAppSettings blockedExtensions][sw.tag] blocked:sw.on]; }
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES]; XSAppSettings *s = [XSAppSettings shared];
    if (self.mode == 0) s.themeMode = (XSThemeMode)ip.row; else if (self.mode == 1) s.visualStyle = (XSVisualStyle)ip.row; else if (self.mode == 2) s.accentIndex = ip.row;
}
@end

@interface XSAboutViewController : UITableViewController
@end
@implementation XSAboutViewController { UILabel *_titleLbl, *_authorLbl, *_verLbl; NSInteger _eggTaps; }
- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"О приложении";
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,128)]; hdr.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [hdr addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(headerTapped)]];
    _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(16,22,hdr.bounds.size.width-32,34)]; _titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth; _titleLbl.textAlignment = (NSTextAlignment)1; _titleLbl.font = [UIFont boldSystemFontOfSize:26]; _titleLbl.text = @"XShare \uF8FF"; [hdr addSubview:_titleLbl];
    _authorLbl = [[UILabel alloc] initWithFrame:CGRectMake(16,62,hdr.bounds.size.width-32,22)]; _authorLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth; _authorLbl.textAlignment = (NSTextAlignment)1; _authorLbl.font = [UIFont systemFontOfSize:16]; _authorLbl.text = @"by Derix :)"; [hdr addSubview:_authorLbl];
    _verLbl = [[UILabel alloc] initWithFrame:CGRectMake(16,88,hdr.bounds.size.width-32,20)]; _verLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth; _verLbl.textAlignment = (NSTextAlignment)1; _verLbl.font = [UIFont systemFontOfSize:14]; _verLbl.text = [NSString stringWithFormat:@"Версия %@", XSAppVersionText()]; [hdr addSubview:_verLbl];
    self.tableView.tableHeaderView = hdr; [self applyTheme];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
- (void)applyTheme { XSThemePalette *pal = XSCurrentPalette(self.view); XSStyleGroupedTable(self.tableView, pal); _titleLbl.textColor = pal.text; _authorLbl.textColor = pal.subtext; _verLbl.textColor = pal.subtext; [self.tableView reloadData]; }
- (void)headerTapped { if (++_eggTaps >= 5) { _eggTaps = 0; [self presentViewController:[[UINavigationController alloc] initWithRootViewController:[[XSFlappyGameViewController alloc] init]] animated:YES completion:nil]; } }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 2; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return 3; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSString *rid = ip.section == 0 ? @"info" : @"link";
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:rid] ?: [[UITableViewCell alloc] initWithStyle:(ip.section == 0 ? UITableViewCellStyleValue1 : UITableViewCellStyleSubtitle) reuseIdentifier:rid];
    XSThemePalette *pal = XSCurrentPalette(self.view); c.backgroundColor = pal.card; c.textLabel.textColor = pal.text; c.detailTextLabel.textColor = pal.subtext;
    if (ip.section == 0) {
        c.selectionStyle = UITableViewCellSelectionStyleNone; c.accessoryType = UITableViewCellAccessoryNone; c.imageView.image = nil;
        if (ip.row == 0) { c.textLabel.text = @"Телефон"; c.detailTextLabel.text = XSHumanDeviceModel(); }
        else if (ip.row == 1) { c.textLabel.text = @"Версия iOS"; c.detailTextLabel.text = [UIDevice currentDevice].systemVersion; }
        else { c.textLabel.text = @"Архитектура"; c.detailTextLabel.text = XSDeviceArchitecture(); }
    } else {
        c.selectionStyle = UITableViewCellSelectionStyleDefault; c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        if (ip.row == 0) { c.textLabel.text = @"Разработчик"; c.detailTextLabel.text = @"github.com/Derix1009"; c.imageView.image = XSBadgeIconGitHub(); }
        else if (ip.row == 1) { c.textLabel.text = @"Новости и обновления"; c.detailTextLabel.text = @"@teacher_jailbreak"; c.imageView.image = XSBadgeIconTelegram(); }
        else { c.textLabel.text = @"Официальный сайт"; c.detailTextLabel.text = @"xshareru.web.app"; c.imageView.image = XSBadgeIconSite(); }
    }
    return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 1) {
        NSArray *urls = @[@"https://github.com/Derix1009/XShare-iOS", @"https://t.me/teacher_jailbreak", @"https://xshareru.web.app/"];
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:urls[ip.row]]];
    }
}
@end

@implementation XSProfileViewController
- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }
- (void)viewDidLoad { [super viewDidLoad]; self.title = @"Профиль"; [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil]; [self applyTheme]; }
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)traitCollectionDidChange:(UITraitCollection *)p { [super traitCollectionDidChange:p]; [self applyTheme]; }
- (void)applyTheme { XSStyleGroupedTable(self.tableView, XSCurrentPalette(self.view)); [self.tableView reloadData]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 3; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return s == 1 ? 5 : 1; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return @[@"УСТРОЙСТВО", @"НАСТРОЙКИ", @"ИНФОРМАЦИЯ"][s]; }
- (void)tableView:(UITableView *)tv willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    if ([view isKindOfClass:[UITableViewHeaderFooterView class]]) ((UITableViewHeaderFooterView *)view).textLabel.textColor = XSCurrentPalette(self.view).subtext;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"p"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"p"];
    XSThemePalette *pal = XSCurrentPalette(self.view); c.backgroundColor = pal.card; c.textLabel.textColor = pal.text; c.detailTextLabel.textColor = pal.subtext;
    c.accessoryType = UITableViewCellAccessoryDisclosureIndicator; c.imageView.image = nil;
    if (ip.section == 0) {
        c.textLabel.text = XSHumanDeviceModel(); c.detailTextLabel.text = @"Принятые файлы (Documents/XShare)";
        c.imageView.image = XSRoundedLogo([UIImage imageNamed:@"xshare_logo.png"], 40.0f);
    } else if (ip.section == 1) {
        c.textLabel.text = @[@"Тема", @"Стиль приложения", @"Акцентный цвет", @"Фильтр форматов", @"Оптимизация"][ip.row];
        c.detailTextLabel.text = @[@"Светлая, тёмная или системная", @"Классический, Liquid Glass или iOS 6", @"Цвет кнопок и выделений", @"Отключение типов файлов", @"Плавные анимации Liquid Glass"][ip.row];
    } else {
        c.textLabel.text = @"О приложении"; c.detailTextLabel.text = [NSString stringWithFormat:@"XShare · %@", XSAppVersionText()];
    }
    return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0) [self.navigationController pushViewController:[[XSReceivedFilesVC alloc] init] animated:YES];
    else if (ip.section == 1) { XSSettingsDetailVC *vc = [[XSSettingsDetailVC alloc] init]; vc.mode = ip.row; [self.navigationController pushViewController:vc animated:YES]; }
    else [self.navigationController pushViewController:[[XSAboutViewController alloc] init] animated:YES];
}
@end