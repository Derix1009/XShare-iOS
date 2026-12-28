#import <UIKit/UIKit.h>
#import "XSModels.h"

@interface XSSendViewController : UIViewController
@property (nonatomic, strong) NSArray *nearbyDevices;
@property (nonatomic, strong) XSPairingInvitation *invitation;
@property (nonatomic, strong) XSTransferProgress *transferProgress;
@property (nonatomic, copy) NSString *transferStatus;

- (void)refreshData;
@end