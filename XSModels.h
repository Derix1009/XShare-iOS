#import <UIKit/UIKit.h>

extern NSString * const XSThemeDidChangeNotification;
extern NSInteger const XSMaxChatMessageLength;

typedef NS_ENUM(NSInteger, XSThemeMode) {
    XSThemeModeSystem = 0,
    XSThemeModeLight = 1,
    XSThemeModeDark = 2
};

typedef NS_ENUM(NSInteger, XSVisualStyle) {
    XSVisualStyleClassic = 0,
    XSVisualStyleLiquidGlass = 1
};

@interface XSNearbyDevice : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *host;
@property (nonatomic, assign) NSInteger port;
@property (nonatomic, copy) NSString *token;
@end

@interface XSTransferFileInfo : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) int64_t sizeBytes;
@end

@interface XSIncomingTransfer : NSObject
@property (nonatomic, copy) NSString *transferId;
@property (nonatomic, copy) NSString *senderName;
@property (nonatomic, strong) NSArray *files;
- (int64_t)totalBytes;
@end

@interface XSOutgoingFile : NSObject
@property (nonatomic, copy) NSString *filePath;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) int64_t sizeBytes;
@end

@interface XSChatMessage : NSObject
@property (nonatomic, copy) NSString *peerHost;
@property (nonatomic, copy) NSString *peerName;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, assign) BOOL outgoing;
@property (nonatomic, strong) NSDate *timestamp;
@end

@interface XSTransferProgress : NSObject
@property (nonatomic, copy) NSString *direction;
@property (nonatomic, assign) int64_t completedBytes;
@property (nonatomic, assign) int64_t totalBytes;
@property (nonatomic, copy) NSString *currentFile;
- (float)fraction;
@end

@interface XSPairingInvitation : NSObject
@property (nonatomic, copy) NSString *host;
@property (nonatomic, assign) NSInteger port;
@property (nonatomic, copy) NSString *token;
@property (nonatomic, copy) NSString *deviceName;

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
NSString *XSReceivedDirectoryPath(void);
NSString *XSSafeFileName(NSString *value);