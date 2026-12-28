#import "XSModels.h"
#import <sys/utsname.h>

NSString * const XSThemeDidChangeNotification = @"XSThemeDidChangeNotification";
NSInteger const XSMaxChatMessageLength = 2000;

@implementation XSNearbyDevice @end
@implementation XSTransferFileInfo @end
@implementation XSIncomingTransfer
- (int64_t)totalBytes { int64_t s = 0; for (XSTransferFileInfo *f in self.files) s += f.sizeBytes; return s; }
@end
@implementation XSOutgoingFile @end
@implementation XSChatMessage @end
@implementation XSTransferProgress
- (float)fraction {
    if (self.totalBytes <= 0) return 1.0f;
    float f = (float)((double)self.completedBytes / (double)self.totalBytes);
    return f < 0.0f ? 0.0f : (f > 1.0f ? 1.0f : f);
}
@end

static NSString *XSUrlEncode(NSString *str) {
    NSData *data = [str dataUsingEncoding:NSUTF8StringEncoding];
    const uint8_t *bytes = (const uint8_t *)data.bytes;
    NSMutableString *out = [NSMutableString stringWithCapacity:data.length * 2];
    for (NSUInteger i = 0; i < data.length; i++) {
        uint8_t c = bytes[i];
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~') [out appendFormat:@"%c", c];
        else if (c == ' ') [out appendString:@"+"];
        else [out appendFormat:@"%%%02X", c];
    }
    return out;
}
static NSString *XSUrlDecode(NSString *str) {
    NSString *p = [str stringByReplacingOccurrencesOfString:@"+" withString:@" "];
    NSMutableData *data = [NSMutableData data];
    for (NSUInteger i = 0; i < p.length; i++) {
        if ([p characterAtIndex:i] == '%' && i + 2 < p.length) {
            unsigned int val = 0;
            if ([[NSScanner scannerWithString:[p substringWithRange:NSMakeRange(i + 1, 2)]] scanHexInt:&val]) {
                uint8_t b = (uint8_t)val; [data appendBytes:&b length:1]; i += 2; continue;
            }
        }
        [data appendData:[[p substringWithRange:NSMakeRange(i, 1)] dataUsingEncoding:NSUTF8StringEncoding]];
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}
static BOOL XSIsValidHexToken(NSString *t) {
    if (t.length != 64) return NO;
    for (NSUInteger i = 0; i < 64; i++) { unichar c = [t characterAtIndex:i]; if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return NO; }
    return YES;
}

@implementation XSPairingInvitation
- (XSNearbyDevice *)toNearbyDevice {
    XSNearbyDevice *d = [[XSNearbyDevice alloc] init];
    d.name = self.deviceName; d.host = self.host; d.port = self.port; d.token = self.token; return d;
}
- (NSString *)toQrPayload {
    return [NSString stringWithFormat:@"xshare://pair?version=3&host=%@&port=%ld&token=%@&name=%@",
            XSUrlEncode(self.host), (long)self.port, XSUrlEncode(self.token), XSUrlEncode(self.deviceName)];
}
+ (XSPairingInvitation *)parsePayload:(NSString *)payload error:(NSError **)error {
    NSError * (^mkErr)(NSString *) = ^NSError *(NSString *msg) { return [NSError errorWithDomain:@"XShare" code:1 userInfo:@{NSLocalizedDescriptionKey: msg}]; };
    if (!payload || payload.length > 2048 || ![payload hasPrefix:@"xshare://pair?"]) { if (error) *error = mkErr(@"Это не QR-код XShare"); return nil; }
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    for (NSString *pair in [[payload substringFromIndex:14] componentsSeparatedByString:@"&"]) {
        NSRange eq = [pair rangeOfString:@"="];
        if (eq.location == NSNotFound || eq.location == 0) { if (error) *error = mkErr(@"Некорректный QR-код"); return nil; }
        dict[XSUrlDecode([pair substringToIndex:eq.location])] = XSUrlDecode([pair substringFromIndex:eq.location + 1]);
    }
    if (![dict[@"version"] isEqualToString:@"3"]) { if (error) *error = mkErr(@"Нужна версия QR-кода v3"); return nil; }
    NSString *host = dict[@"host"] ?: @"", *token = dict[@"token"] ?: @"", *name = dict[@"name"] ?: @"";
    NSInteger port = [dict[@"port"] integerValue];
    if (host.length == 0 || host.length > 64 || port < 1 || port > 65535 || !XSIsValidHexToken(token) || name.length == 0 || name.length > 64) {
        if (error) *error = mkErr(@"Недействительные данные в QR-коде"); return nil;
    }
    XSPairingInvitation *inv = [[XSPairingInvitation alloc] init];
    inv.host = host; inv.port = port; inv.token = token; inv.deviceName = name;
    return inv;
}
@end

@implementation XSAppSettings { NSString *_deviceId; }
+ (instancetype)shared { static XSAppSettings *i = nil; static dispatch_once_t t; dispatch_once(&t, ^{ i = [[XSAppSettings alloc] init]; }); return i; }
- (instancetype)init {
    if (self = [super init]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _deviceId = [ud stringForKey:@"xshare_device_id"];
        if (_deviceId.length == 0) {
            NSString *u = [[[NSUUID UUID] UUIDString] stringByReplacingOccurrencesOfString:@"-" withString:@""];
            _deviceId = [[u substringToIndex:MIN((NSUInteger)8, u.length)] lowercaseString];
            [ud setObject:_deviceId forKey:@"xshare_device_id"];
        }
        if ([ud objectForKey:@"xshare_animations"] == nil) [ud setBool:YES forKey:@"xshare_animations"];
        if ([ud objectForKey:@"xshare_accent_idx"] == nil) [ud setInteger:4 forKey:@"xshare_accent_idx"];
        if ([ud objectForKey:@"xshare_visual_style"] == nil) {
#ifdef XSHARE_LEGACY
            [ud setInteger:XSVisualStyleIOS6 forKey:@"xshare_visual_style"];
#else
            [ud setInteger:XSVisualStyleLiquidGlass forKey:@"xshare_visual_style"];
#endif
        }
        [ud synchronize];
    }
    return self;
}
- (XSThemeMode)themeMode { return (XSThemeMode)[[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_theme_mode"]; }
- (void)setThemeMode:(XSThemeMode)m { [[NSUserDefaults standardUserDefaults] setInteger:m forKey:@"xshare_theme_mode"]; [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil]; }
- (XSVisualStyle)visualStyle { return (XSVisualStyle)[[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_visual_style"]; }
- (void)setVisualStyle:(XSVisualStyle)s { [[NSUserDefaults standardUserDefaults] setInteger:s forKey:@"xshare_visual_style"]; [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil]; }
- (NSInteger)accentIndex { return [[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_accent_idx"]; }
- (void)setAccentIndex:(NSInteger)i { [[NSUserDefaults standardUserDefaults] setInteger:i forKey:@"xshare_accent_idx"]; [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil]; }
- (BOOL)animationsEnabled { return [[NSUserDefaults standardUserDefaults] boolForKey:@"xshare_animations"]; }
- (void)setAnimationsEnabled:(BOOL)a { [[NSUserDefaults standardUserDefaults] setBool:a forKey:@"xshare_animations"]; }
- (NSString *)deviceId { return _deviceId; }
+ (NSArray *)accentNames { return @[@"Красный", @"Оранжевый", @"Жёлтый", @"Зелёный", @"Синий", @"Фиолетовый"]; }
+ (NSArray *)accentColors {
    return @[
        [UIColor colorWithRed:0.83 green:0.18 blue:0.18 alpha:1], [UIColor colorWithRed:0.90 green:0.32 blue:0.00 alpha:1],
        [UIColor colorWithRed:0.72 green:0.53 blue:0.00 alpha:1], [UIColor colorWithRed:0.18 green:0.49 blue:0.20 alpha:1],
        [UIColor colorWithRed:0.04 green:0.52 blue:1.00 alpha:1], [UIColor colorWithRed:0.49 green:0.34 blue:0.76 alpha:1]
    ];
}
+ (NSArray *)blockedExtensions { return @[@"PNG", @"JPG", @"MP3", @"MP4", @"APK", @"AAB", @"EXE", @"TXT", @"PPTX", @"XLSX", @"DOCX", @"HTML", @"JS"]; }
- (BOOL)isExtensionBlocked:(NSString *)ext { return ext.length > 0 && [[NSUserDefaults standardUserDefaults] boolForKey:[NSString stringWithFormat:@"xshare_block_%@", [ext uppercaseString]]]; }
- (void)setExtension:(NSString *)ext blocked:(BOOL)b { [[NSUserDefaults standardUserDefaults] setBool:b forKey:[NSString stringWithFormat:@"xshare_block_%@", [ext uppercaseString]]]; }
- (UIColor *)currentAccentColor { NSArray *c = [XSAppSettings accentColors]; NSInteger i = self.accentIndex; return c[(i >= 0 && i < (NSInteger)c.count) ? i : 4]; }
- (BOOL)isDarkForTraitCollection:(UITraitCollection *)traits {
    if (self.themeMode == XSThemeModeDark) return YES;
    if (self.themeMode == XSThemeModeLight) return NO;
#ifdef XSHARE_LEGACY
    return NO;
#else
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    if (traits && [traits respondsToSelector:@selector(userInterfaceStyle)]) return traits.userInterfaceStyle == UIUserInterfaceStyleDark;
#endif
    return NO;
#endif
}
@end

NSString *XSFormatBytes(int64_t bytes) {
    if (bytes < 1024) return [NSString stringWithFormat:@"%lld Б", bytes];
    NSArray *u = @[@"КБ", @"МБ", @"ГБ", @"ТБ"]; double s = (double)bytes; NSInteger i = -1;
    while (s >= 1024.0 && i < 3) { s /= 1024.0; i++; }
    return [NSString stringWithFormat:@"%.1f %@", s, u[i]];
}

NSString *XSHumanDeviceModel(void) {
    struct utsname sysInfo; uname(&sysInfo);
    NSString *code = [NSString stringWithCString:sysInfo.machine encoding:NSUTF8StringEncoding] ?: @"";
    NSDictionary *map = @{
        @"iPhone3,1": @"iPhone 4", @"iPhone3,2": @"iPhone 4", @"iPhone3,3": @"iPhone 4", @"iPhone4,1": @"iPhone 4s",
        @"iPhone5,1": @"iPhone 5", @"iPhone5,2": @"iPhone 5", @"iPhone5,3": @"iPhone 5c", @"iPhone5,4": @"iPhone 5c",
        @"iPhone6,1": @"iPhone 5s", @"iPhone6,2": @"iPhone 5s", @"iPhone7,2": @"iPhone 6", @"iPhone7,1": @"iPhone 6 Plus",
        @"iPhone8,1": @"iPhone 6s", @"iPhone8,2": @"iPhone 6s Plus", @"iPhone8,4": @"iPhone SE (1 gen)",
        @"iPhone9,1": @"iPhone 7", @"iPhone9,3": @"iPhone 7", @"iPhone9,2": @"iPhone 7 Plus", @"iPhone9,4": @"iPhone 7 Plus",
        @"iPhone10,1": @"iPhone 8", @"iPhone10,4": @"iPhone 8", @"iPhone10,2": @"iPhone 8 Plus", @"iPhone10,5": @"iPhone 8 Plus",
        @"iPhone10,3": @"iPhone X", @"iPhone10,6": @"iPhone X", @"iPhone11,2": @"iPhone XS", @"iPhone11,4": @"iPhone XS Max",
        @"iPhone11,6": @"iPhone XS Max", @"iPhone11,8": @"iPhone XR", @"iPhone12,1": @"iPhone 11", @"iPhone12,3": @"iPhone 11 Pro",
        @"iPhone12,5": @"iPhone 11 Pro Max", @"iPhone12,8": @"iPhone SE (2 gen)", @"iPhone13,1": @"iPhone 12 mini",
        @"iPhone13,2": @"iPhone 12", @"iPhone13,3": @"iPhone 12 Pro", @"iPhone13,4": @"iPhone 12 Pro Max",
        @"iPhone14,4": @"iPhone 13 mini", @"iPhone14,5": @"iPhone 13", @"iPhone14,2": @"iPhone 13 Pro", @"iPhone14,3": @"iPhone 13 Pro Max",
        @"iPhone14,6": @"iPhone SE (3 gen)", @"iPhone14,7": @"iPhone 14", @"iPhone14,8": @"iPhone 14 Plus",
        @"iPhone15,2": @"iPhone 14 Pro", @"iPhone15,3": @"iPhone 14 Pro Max", @"iPhone15,4": @"iPhone 15",
        @"iPhone15,5": @"iPhone 15 Plus", @"iPhone16,1": @"iPhone 15 Pro", @"iPhone16,2": @"iPhone 15 Pro Max",
        @"iPhone17,3": @"iPhone 16", @"iPhone17,4": @"iPhone 16 Plus", @"iPhone17,1": @"iPhone 16 Pro",
        @"iPhone17,2": @"iPhone 16 Pro Max", @"iPhone17,5": @"iPhone 16e"
    };
    if (map[code]) return map[code];
    if (code.length > 0 && ![code isEqualToString:@"x86_64"] && ![code isEqualToString:@"arm64"]) return code;
    return [UIDevice currentDevice].model ?: @"iPhone";
}
NSString *XSDeviceArchitecture(void) {
#if __LP64__
    return @"arm64";
#else
    return @"armv7";
#endif
}
NSString *XSDeviceDisplayName(void) {
    NSString *h = XSHumanDeviceModel();
    return h.length > 32 ? [h substringToIndex:32] : h;
}
NSString *XSReceivedDirectoryPath(void) {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: NSTemporaryDirectory();
    NSString *dir = [docs stringByAppendingPathComponent:@"XShare"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}
NSString *XSSafeFileName(NSString *value) {
    if (value.length == 0) return @"file";
    NSCharacterSet *bad = [NSCharacterSet characterSetWithCharactersInString:@"/\\:*?\"<>|\r\n\t"];
    NSString *j = [[[value componentsSeparatedByCharactersInSet:bad] componentsJoinedByString:@"_"]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    j = [j stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]];
    if (j.length > 180) j = [j substringToIndex:180];
    return j.length > 0 ? j : @"file";
}