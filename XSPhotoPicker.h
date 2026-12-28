#import <UIKit/UIKit.h>

@interface XSMultiPhotoPickerVC : UIViewController
@property (nonatomic, assign) NSInteger maxSelection; // по умолчанию 10
@property (nonatomic, copy) void (^onPickedFiles)(NSArray *outgoingFiles);
@end