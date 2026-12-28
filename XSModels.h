#import <UIKit/UIKit.h>

extern NSString * const XSThemeDidChangeNotification;
extern NSInteger const XSMaxChatMessageLength;

typedef NS_ENUM(NSInteger, XSThemeMode) { XSThemeModeSystem = 0, XSThemeModeLight = 1, XSThemeModeDark = 2 };
typedef NS_ENUM(NSInteger, XSVisualStyle) { XSVisualStyleClassic = 0, XSVisualStyleLiquidGlass = 1, XSVisualStyleIOS6 = 2 };

@interface XSNearbyDevice : NSObject
@property (nonatomic, copy) NSString *name, *host, *token;
@property (nonatomic, assign) NSInteger port;
@end

@interface XSTransferFileInfo : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) int64_t sizeBytes;
@end

@interface XSIncomingTransfer : NSObject
@property (nonatomic, copy) NSString *transferId, *senderName;
@property (nonatomic, strong) NSArray *files;
- (int64_t)totalBytes;
@end

@interface XSOutgoingFile : NSObject
@property (nonatomic, copy) NSString *filePath, *name;
@property (nonatomic, assign) int64_t sizeBytes;
@end

@interface XSChatMessage : NSObject
@property (nonatomic, copy) NSString *peerHost, *peerName, *text;
@property (nonatomic, assign) BOOL outgoing;
@property (nonatomic, strong) NSDate *timestamp;
@end

@interface XSTransferProgress : NSObject
@property (nonatomic, copy) NSString *direction, *currentFile;
@property (nonatomic, assign) int64_t completedBytes, totalBytes;
- (float)fraction;
@end

@interface XSPairingInvitation : NSObject
@property (nonatomic, copy) NSString *host, *token, *deviceName;
@property (nonatomic, assign) NSInteger port;
- (XSNearbyDevice *)toNearbyDevice;
- (NSString *)toQrPayload;
+ (XSPairingInvitation *)parsePayload:(NSString *)payload error:(NSError **)error;
@end

@interface XSAppSettings : NSObject
+ (instancetype)shared;
@property (nonatomic, assign) XSThemeMode themeMode;
@property (nonatomic, assign) XSVisualStyle visualStyle;
@property (nonatomic, assign) NSInteger accentIndex;
@property (nonatomic, assign) BOOL animationsEnabled;
@property (nonatomic, copy, readonly) NSString *deviceId;
+ (NSArray *)accentNames;
+ (NSArray *)accentColors;
+ (NSArray *)blockedExtensions;
- (BOOL)isExtensionBlocked:(NSString *)ext;
- (void)setExtension:(NSString *)ext blocked:(BOOL)blocked;
- (UIColor *)currentAccentColor;
- (BOOL)isDarkForTraitCollection:(UITraitCollection *)traits;
@end

NSString *XSFormatBytes(int64_t bytes);
NSString *XSDeviceDisplayName(void);
NSString *XSHumanDeviceModel(void);
NSString *XSDeviceArchitecture(void);
NSString *XSReceivedDirectoryPath(void);
NSString *XSSafeFileName(NSString *value);