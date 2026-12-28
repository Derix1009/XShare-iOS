#import <Foundation/Foundation.h>
#import "XSModels.h"

@interface XSDeviceDiscovery : NSObject
@property (nonatomic, copy) void (^onDevicesChanged)(NSArray *devices);
@property (nonatomic, copy) void (^onError)(NSString *message);
- (instancetype)initWithDeviceId:(NSString *)deviceId;
- (void)startWithPort:(NSInteger)port token:(NSString *)token;
- (void)stop;
@end