#import <UIKit/UIKit.h>
#import "XSModels.h"

@interface XSChatViewController : UIViewController
@property (nonatomic, strong) NSArray *nearbyDevices;
@property (nonatomic, strong) NSMutableArray *allMessages;
- (void)refreshData;
@end