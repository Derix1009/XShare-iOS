#import <Foundation/Foundation.h>
#import "XSModels.h"

@interface XSTransferServer : NSObject
@property (nonatomic, copy) void (^onIncomingTransfer)(XSIncomingTransfer *offer);
@property (nonatomic, copy) void (^onIncomingChat)(XSChatMessage *message);
@property (nonatomic, copy) void (^onProgress)(XSTransferProgress *progress);
@property (nonatomic, copy) void (^onComplete)(NSString *message, BOOL success);
@property (nonatomic, copy) void (^onError)(NSString *message);

- (XSPairingInvitation *)startWithError:(NSError **)error;
- (void)stop;
- (void)respondToOffer:(NSString *)transferId accepted:(BOOL)accepted;

+ (BOOL)sendChatMessage:(NSString *)message senderName:(NSString *)senderName toDevice:(XSNearbyDevice *)device error:(NSError **)error;
+ (BOOL)sendFiles:(NSArray *)files senderName:(NSString *)senderName toDevice:(XSNearbyDevice *)device onProgress:(void (^)(XSTransferProgress *progress))onProgress error:(NSError **)error;
+ (NSString *)localWifiIPv4Address;
@end