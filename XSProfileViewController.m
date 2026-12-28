#import "XSProfileViewController.h"
#import "XSModels.h"
#import "XSUIHelpers.h"

@interface XSReceivedFilesVC : UITableViewController
@end
@implementation XSReceivedFilesVC {
    NSArray *_files;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Файлы XShare";
    [self reloadFiles];
}
- (void)reloadFiles {
    _files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:XSReceivedDirectoryPath() error:nil] ?: @[];
    [self.tableView reloadData];
}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)_files.count; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"f"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"f"];
    NSString *name = _files[ip.row];
    NSString *path = [XSReceivedDirectoryPath() stringByAppendingPathComponent:name];
    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil];
    c.textLabel.text = name;
    c.detailTextLabel.text = XSFormatBytes([attr[NSFileSize] longLongValue]);
    return c;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSURL *url = [NSURL fileURLWithPath:[XSReceivedDirectoryPath() stringByAppendingPathComponent:_files[ip.row]]];
    Class actCls = NSClassFromString(@"UIActivityViewController");
    if (actCls) {
        UIViewController *avc = [[actCls alloc] initWithActivityItems:@[url] applicationActivities:nil];
        [self presentViewController:avc animated:YES completion:nil];
    } else {
        XSShowAlert(self, _files[ip.row], url.path);
    }
}
- (void)tableView:(UITableView *)tv commitEditingStyle:(UITableViewCellEditingStyle)st forRowAtIndexPath:(NSIndexPath *)ip {
    if (st == UITableViewCellEditingStyleDelete) {
        [[NSFileManager defaultManager] removeItemAtPath:[XSReceivedDirectoryPath() stringByAppendingPathComponent:_files[ip.row]] error:nil];
        [self reloadFiles];
    }
}
@end

@interface XSSettingsDetailVC : UITableViewController
@property (nonatomic, assign) NSInteger mode; // 0=Theme, 1=Style, 2=Accent, 3=Extensions
@end
@implementation XSSettingsDetailVC
- (void)viewDidLoad {
    [super viewDidLoad];
    NSArray *titles = @[@"Тема", @"Стиль интерфейса", @"Акцентный цвет", @"Фильтр форматов"];
    self.title = titles[self.mode];
}
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    if (self.mode == 0) return 3;
    if (self.mode == 1) return 2;
    if (self.mode == 2) return (NSInteger)[XSAppSettings accentNames].count;
    return (NSInteger)[XSAppSettings blockedExtensions].count;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"d"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"d"];
    XSAppSettings *s = [XSAppSettings shared];
    c.accessoryView = nil;
    c.accessoryType = UITableViewCellAccessoryNone;
    if (self.mode == 0) {
        c.textLabel.text = @[@"Как на устройстве", @"Светлая", @"Тёмная"][ip.row];
        if ((NSInteger)s.themeMode == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark;
    } else if (self.mode == 1) {
        c.textLabel.text = @[@"Классический", @"Liquid Glass (полупрозрачный)"][ip.row];
        if ((NSInteger)s.visualStyle == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark;
    } else if (self.mode == 2) {
        c.textLabel.text = [XSAppSettings accentNames][ip.row];
        c.textLabel.textColor = [XSAppSettings accentColors][ip.row];
        if (s.accentIndex == ip.row) c.accessoryType = UITableViewCellAccessoryCheckmark;
    } else {
        NSString *ext = [XSAppSettings blockedExtensions][ip.row];
        c.textLabel.text = [NSString stringWithFormat:@"Отключить передачу %@", ext];
        UISwitch *sw = [[UISwitch alloc] init];
        sw.tag = ip.row;
        sw.on = [s isExtensionBlocked:ext];
        [sw addTarget:self action:@selector(extToggled:) forControlEvents:UIControlEventValueChanged];
        c.accessoryView = sw;
    }
    return c;
}
- (void)extToggled:(UISwitch *)sw {
    NSString *ext = [XSAppSettings blockedExtensions][sw.tag];
    [[XSAppSettings shared] setExtension:ext blocked:sw.on];
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    XSAppSettings *s = [XSAppSettings shared];
    if (self.mode == 0) s.themeMode = (XSThemeMode)ip.row;
    else if (self.mode == 1) s.visualStyle = (XSVisualStyle)ip.row;
    else if (self.mode == 2) s.accentIndex = ip.row;
    [tv reloadData];
}
@end

@implementation XSProfileViewController {
    NSInteger _footerTaps;
}
- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Профиль";
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyTheme) name:XSThemeDidChangeNotification object:nil];
    [self applyTheme];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)applyTheme {
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.tableView.backgroundColor = pal.background;
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 4; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s {
    if (s == 0) return 1;
    if (s == 1) return 4;
    if (s == 2) return 2;
    return 1;
}
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s {
    return @[@"УСТРОЙСТВО", @"НАСТРОЙКИ", @"О ПРОГРАММЕ", @""][s];
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [tv dequeueReusableCellWithIdentifier:@"p"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"p"];
    XSThemePalette *pal = XSCurrentPalette(self.view);
    c.backgroundColor = pal.card;
    c.textLabel.textColor = pal.text;
    c.detailTextLabel.textColor = pal.subtext;
    c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    c.imageView.image = nil;

    if (ip.section == 0) {
        c.textLabel.text = XSDeviceDisplayName();
        c.detailTextLabel.text = @"Принятые файлы (Documents/XShare)";
        UIImage *logo = [UIImage imageNamed:@"xshare_logo.png"];
        if (logo) c.imageView.image = logo;
    } else if (ip.section == 1) {
        NSArray *titles = @[@"Тема", @"Стиль приложения", @"Акцентный цвет", @"Фильтр форматов"];
        NSArray *subs = @[@"Светлая, тёмная или системная", @"Классический или Liquid Glass", @"Цвет интерфейса", @"Отключение типов файлов при отправке"];
        c.textLabel.text = titles[ip.row];
        c.detailTextLabel.text = subs[ip.row];
    } else if (ip.section == 2) {
        c.textLabel.text = ip.row == 0 ? @"Исходный код на GitHub" : @"Официальный сайт";
        c.detailTextLabel.text = ip.row == 0 ? @"github.com/Derix1009/XShare" : @"xshareru.web.app";
    } else {
        c.textLabel.text = @"XShare by Custom App Company";
        c.detailTextLabel.text = @"Версия 1.1.0 · iOS 5 – 27";
        c.accessoryType = UITableViewCellAccessoryNone;
    }
    return c;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0) {
        [self.navigationController pushViewController:[[XSReceivedFilesVC alloc] init] animated:YES];
    } else if (ip.section == 1) {
        XSSettingsDetailVC *vc = [[XSSettingsDetailVC alloc] init];
        vc.mode = ip.row;
        [self.navigationController pushViewController:vc animated:YES];
    } else if (ip.section == 2) {
        NSString *url = ip.row == 0 ? @"https://github.com/Derix1009/XShare" : @"https://xshareru.web.app/";
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:url]];
    } else {
        _footerTaps++;
        if (_footerTaps >= 5) {
            _footerTaps = 0;
            UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[XSFlappyGameViewController alloc] init]];
            [self presentViewController:nav animated:YES completion:nil];
        }
    }
}
@end