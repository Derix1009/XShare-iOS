#import "XSModels.h"
#import <sys/utsname.h>

NSString * const XSThemeDidChangeNotification = @"XSThemeDidChangeNotification";
NSInteger const XSMaxChatMessageLength = 2000;

@implementation XSNearbyDevice @end
@implementation XSTransferFileInfo @end
@implementation XSIncomingTransfer
- (int64_t)totalBytes {
    int64_t sum = 0;
    for (XSTransferFileInfo *f in self.files) sum += f.sizeBytes;
    return sum;
}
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
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
            (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~') {
            [out appendFormat:@"%c", c];
        } else if (c == ' ') {
            [out appendString:@"+"];
        } else {
            [out appendFormat:@"%%%02X", c];
        }
    }
    return out;
}

static NSString *XSUrlDecode(NSString *str) {
    NSString *plusReplaced = [str stringByReplacingOccurrencesOfString:@"+" withString:@" "];
    NSMutableData *data = [NSMutableData data];
    NSUInteger len = plusReplaced.length;
    for (NSUInteger i = 0; i < len; i++) {
        unichar ch = [plusReplaced characterAtIndex:i];
        if (ch == '%' && i + 2 < len) {
            NSString *hex = [plusReplaced substringWithRange:NSMakeRange(i + 1, 2)];
            unsigned int val = 0;
            if ([[NSScanner scannerWithString:hex] scanHexInt:&val]) {
                uint8_t b = (uint8_t)val;
                [data appendBytes:&b length:1];
                i += 2;
                continue;
            }
        }
        NSString *sub = [plusReplaced substringWithRange:NSMakeRange(i, 1)];
        [data appendData:[sub dataUsingEncoding:NSUTF8StringEncoding]];
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}

static BOOL XSIsValidHexToken(NSString *token) {
    if (token.length != 64) return NO;
    for (NSUInteger i = 0; i < 64; i++) {
        unichar c = [token characterAtIndex:i];
        if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return NO;
    }
    return YES;
}

@implementation XSPairingInvitation
- (XSNearbyDevice *)toNearbyDevice {
    XSNearbyDevice *d = [[XSNearbyDevice alloc] init];
    d.name = self.deviceName; d.host = self.host; d.port = self.port; d.token = self.token;
    return d;
}
- (NSString *)toQrPayload {
    return [NSString stringWithFormat:@"xshare://pair?version=3&host=%@&port=%ld&token=%@&name=%@",
            XSUrlEncode(self.host), (long)self.port, XSUrlEncode(self.token), XSUrlEncode(self.deviceName)];
}
+ (XSPairingInvitation *)parsePayload:(NSString *)payload error:(NSError **)error {
    NSError * (^mkErr)(NSString *) = ^NSError *(NSString *msg) {
        return [NSError errorWithDomain:@"XShare" code:1 userInfo:@{NSLocalizedDescriptionKey: msg}];
    };
    if (!payload || payload.length > 2048 || ![payload hasPrefix:@"xshare://pair?"]) {
        if (error) *error = mkErr(@"Это не QR-код подключения XShare"); return nil;
    }
    NSString *query = [payload substringFromIndex:[@"xshare://pair?" length]];
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    for (NSString *pair in [query componentsSeparatedByString:@"&"]) {
        NSRange eq = [pair rangeOfString:@"="];
        if (eq.location == NSNotFound || eq.location == 0) {
            if (error) *error = mkErr(@"Некорректный QR-код"); return nil;
        }
        dict[XSUrlDecode([pair substringToIndex:eq.location])] = XSUrlDecode([pair substringFromIndex:eq.location + 1]);
    }
    if (![dict[@"version"] isEqualToString:@"3"]) {
        if (error) *error = mkErr(@"Версия QR-кода не поддерживается (нужна v3)"); return nil;
    }
    NSString *host = dict[@"host"] ?: @"";
    NSInteger port = [dict[@"port"] integerValue];
    NSString *token = dict[@"token"] ?: @"";
    NSString *name = dict[@"name"] ?: @"";
    if (host.length == 0 || host.length > 64 || port < 1 || port > 65535 || !XSIsValidHexToken(token) || name.length == 0 || name.length > 64) {
        if (error) *error = mkErr(@"Недействительные данные в QR-коде"); return nil;
    }
    XSPairingInvitation *inv = [[XSPairingInvitation alloc] init];
    inv.host = host; inv.port = port; inv.token = token; inv.deviceName = name;
    return inv;
}
@end

@implementation XSAppSettings {
    NSString *_deviceId;
}
+ (instancetype)shared {
    static XSAppSettings *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [[XSAppSettings alloc] init]; });
    return inst;
}
- (instancetype)init {
    if (self = [super init]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _deviceId = [ud stringForKey:@"xshare_device_id"];
        if (_deviceId.length == 0) {
            NSString *uuid = [[[NSUUID UUID] UUIDString] stringByReplacingOccurrencesOfString:@"-" withString:@""];
            _deviceId = [[uuid substringToIndex:MIN((NSUInteger)8, uuid.length)] lowercaseString];
            [ud setObject:_deviceId forKey:@"xshare_device_id"];
            [ud synchronize];
        }
        if ([ud objectForKey:@"xshare_animations"] == nil) [ud setBool:YES forKey:@"xshare_animations"];
        if ([ud objectForKey:@"xshare_accent_idx"] == nil) [ud setInteger:4 forKey:@"xshare_accent_idx"];
    }
    return self;
}
- (XSThemeMode)themeMode { return (XSThemeMode)[[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_theme_mode"]; }
- (void)setThemeMode:(XSThemeMode)m {
    [[NSUserDefaults standardUserDefaults] setInteger:m forKey:@"xshare_theme_mode"];
    [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil];
}
- (XSVisualStyle)visualStyle { return (XSVisualStyle)[[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_visual_style"]; }
- (void)setVisualStyle:(XSVisualStyle)s {
    [[NSUserDefaults standardUserDefaults] setInteger:s forKey:@"xshare_visual_style"];
    [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil];
}
- (NSInteger)accentIndex { return [[NSUserDefaults standardUserDefaults] integerForKey:@"xshare_accent_idx"]; }
- (void)setAccentIndex:(NSInteger)i {
    [[NSUserDefaults standardUserDefaults] setInteger:i forKey:@"xshare_accent_idx"];
    [[NSNotificationCenter defaultCenter] postNotificationName:XSThemeDidChangeNotification object:nil];
}
- (BOOL)animationsEnabled { return [[NSUserDefaults standardUserDefaults] boolForKey:@"xshare_animations"]; }
- (void)setAnimationsEnabled:(BOOL)a { [[NSUserDefaults standardUserDefaults] setBool:a forKey:@"xshare_animations"]; }
- (NSString *)deviceId { return _deviceId; }

+ (NSArray *)accentNames { return @[@"Красный", @"Оранжевый", @"Жёлтый", @"Зелёный", @"Синий", @"Фиолетовый"]; }
+ (NSArray *)accentColors {
    return @[
        [UIColor colorWithRed:0xBA/255.0 green:0x1A/255.0 blue:0x1A/255.0 alpha:1.0],
        [UIColor colorWithRed:0x9A/255.0 green:0x46/255.0 blue:0x00/255.0 alpha:1.0],
        [UIColor colorWithRed:0x78/255.0 green:0x60/255.0 blue:0x00/255.0 alpha:1.0],
        [UIColor colorWithRed:0x38/255.0 green:0x6A/255.0 blue:0x20/255.0 alpha:1.0],
        [UIColor colorWithRed:0x00/255.0 green:0x61/255.0 blue:0xA4/255.0 alpha:1.0],
        [UIColor colorWithRed:0x67/255.0 green:0x50/255.0 blue:0xA4/255.0 alpha:1.0]
    ];
}
+ (NSArray *)blockedExtensions {
    return @[@"PNG", @"JPG", @"MP3", @"MP4", @"APK", @"AAB", @"EXE", @"TXT", @"PPTX", @"XLSX", @"DOCX", @"HTML", @"JS"];
}
- (BOOL)isExtensionBlocked:(NSString *)ext {
    if (ext.length == 0) return NO;
    return [[NSUserDefaults standardUserDefaults] boolForKey:[NSString stringWithFormat:@"xshare_block_%@", [ext uppercaseString]]];
}
- (void)setExtension:(NSString *)ext blocked:(BOOL)blocked {
    [[NSUserDefaults standardUserDefaults] setBool:blocked forKey:[NSString stringWithFormat:@"xshare_block_%@", [ext uppercaseString]]];
}
- (UIColor *)currentAccentColor {
    NSArray *colors = [XSAppSettings accentColors];
    NSInteger idx = self.accentIndex;
    return colors[(idx >= 0 && idx < (NSInteger)colors.count) ? idx : 4];
}
- (BOOL)isDarkForTraitCollection:(UITraitCollection *)traits {
    if (self.themeMode == XSThemeModeDark) return YES;
    if (self.themeMode == XSThemeModeLight) return NO;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= 130000
    if (traits && [traits respondsToSelector:@selector(userInterfaceStyle)]) {
        return traits.userInterfaceStyle == UIUserInterfaceStyleDark;
    }
#endif
    return NO;
}
@end

NSString *XSFormatBytes(int64_t bytes) {
    if (bytes < 1024) return [NSString stringWithFormat:@"%lld Б", bytes];
    NSArray *units = @[@"КБ", @"МБ", @"ГБ", @"ТБ"];
    double size = (double)bytes;
    NSInteger unit = -1;
    while (size >= 1024.0 && unit < (NSInteger)units.count - 1) { size /= 1024.0; unit++; }
    return [NSString stringWithFormat:@"%.1f %@", size, units[unit]];
}

NSString *XSDeviceDisplayName(void) {
    struct utsname sysInfo; uname(&sysInfo);
    NSString *machine = [NSString stringWithCString:sysInfo.machine encoding:NSUTF8StringEncoding];
    if (machine.length == 0) machine = [UIDevice currentDevice].model ?: @"iPhone";
    if (machine.length > 32) machine = [machine substringToIndex:32];
    return [NSString stringWithFormat:@"iOS-%@", machine];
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
    NSString *joined = [[value componentsSeparatedByCharactersInSet:bad] componentsJoinedByString:@"_"];
    joined = [joined stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    joined = [joined stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]];
    if (joined.length > 180) joined = [joined substringToIndex:180];
    return joined.length > 0 ? joined : @"file";
}