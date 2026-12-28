#import "XSPhotoPicker.h"
#import "XSModels.h"
#import "XSUIHelpers.h"
#import <Photos/Photos.h>
#import <AVFoundation/AVFoundation.h>
#import <dlfcn.h>

@interface XSPhotoGridCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *thumbView;
@property (nonatomic, strong) UILabel *badgeLabel, *videoLabel;
@property (nonatomic, strong) UIView *dimView;
@end

@implementation XSPhotoGridCell
- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        _thumbView = [[UIImageView alloc] initWithFrame:self.contentView.bounds];
        _thumbView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _thumbView.contentMode = UIViewContentModeScaleAspectFill;
        _thumbView.clipsToBounds = YES;
        [self.contentView addSubview:_thumbView];

        _dimView = [[UIView alloc] initWithFrame:self.contentView.bounds];
        _dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _dimView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.25];
        _dimView.hidden = YES;
        [self.contentView addSubview:_dimView];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectMake(frame.size.width - 28, 6, 22, 22)];
        _badgeLabel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleBottomMargin;
        _badgeLabel.layer.cornerRadius = 11; _badgeLabel.clipsToBounds = YES;
        _badgeLabel.layer.borderWidth = 1.5f; _badgeLabel.layer.borderColor = [UIColor whiteColor].CGColor;
        _badgeLabel.textAlignment = (NSTextAlignment)1;
        _badgeLabel.font = [UIFont boldSystemFontOfSize:12];
        _badgeLabel.textColor = [UIColor whiteColor];
        [self.contentView addSubview:_badgeLabel];

        _videoLabel = [[UILabel alloc] initWithFrame:CGRectMake(4, frame.size.height - 20, 44, 16)];
        _videoLabel.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleRightMargin;
        _videoLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.65];
        _videoLabel.textColor = [UIColor whiteColor];
        _videoLabel.font = [UIFont boldSystemFontOfSize:10];
        _videoLabel.textAlignment = (NSTextAlignment)1;
        _videoLabel.layer.cornerRadius = 4; _videoLabel.clipsToBounds = YES;
        _videoLabel.hidden = YES;
        [self.contentView addSubview:_videoLabel];
    }
    return self;
}
@end

@interface XSMultiPhotoPickerVC () <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *assets;
@property (nonatomic, strong) NSMutableArray *selectedAssets;
@property (nonatomic, strong) id imageManager;
@property (nonatomic, strong) UIBarButtonItem *doneItem;
@end

@implementation XSMultiPhotoPickerVC

- (void)viewDidLoad {
    [super viewDidLoad];
    if (self.maxSelection <= 0) self.maxSelection = 10;
    _selectedAssets = [NSMutableArray array];
    XSThemePalette *pal = XSCurrentPalette(self.view);
    self.view.backgroundColor = pal.background;
    XSApplyNavBarStyle(self.navigationController.navigationBar, pal);

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Отмена" style:UIBarButtonItemStylePlain target:self action:@selector(cancelTapped)];
    _doneItem = [[UIBarButtonItem alloc] initWithTitle:@"Готово" style:UIBarButtonItemStyleDone target:self action:@selector(doneTapped)];
    _doneItem.enabled = NO;
    self.navigationItem.rightBarButtonItem = _doneItem;
    [self updateTitle];

    dlopen("/System/Library/Frameworks/Photos.framework/Photos", RTLD_LAZY);
    Class phLib = NSClassFromString(@"PHPhotoLibrary");
    if (!phLib) {
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(24, 120, self.view.bounds.size.width - 48, 80)];
        lbl.textAlignment = (NSTextAlignment)1; lbl.numberOfLines = 0; lbl.textColor = pal.text;
        lbl.text = @"Мультивыбор доступен начиная с iOS 8.";
        [self.view addSubview:lbl];
        return;
    }

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.minimumInteritemSpacing = 2.0f;
    layout.minimumLineSpacing = 2.0f;
    _grid = [[UICollectionView alloc] initWithFrame:self.view.bounds collectionViewLayout:layout];
    _grid.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _grid.backgroundColor = pal.background;
    _grid.dataSource = self; _grid.delegate = self;
    [_grid registerClass:[XSPhotoGridCell class] forCellWithReuseIdentifier:@"ph"];
    [self.view addSubview:_grid];

    [phLib requestAuthorization:^(PHAuthorizationStatus status) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (status == PHAuthorizationStatusAuthorized || status == 4 /* Limited iOS 14+ */) {
                [self loadAssets];
            } else {
                XSShowAlert(self, @"Нет доступа к фото", @"Разрешите доступ к Фото в Настройках устройства.");
            }
        });
    }];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UICollectionViewFlowLayout *l = (UICollectionViewFlowLayout *)_grid.collectionViewLayout;
    CGFloat w = self.view.bounds.size.width;
    NSInteger cols = (w > 600.0f) ? 5 : 3;
    CGFloat side = floorf((float)((w - (cols - 1) * 2.0f) / cols));
    if (l.itemSize.width != side) {
        l.itemSize = CGSizeMake(side, side);
        [l invalidateLayout];
    }
}

- (void)loadAssets {
    _imageManager = [NSClassFromString(@"PHImageManager") defaultManager];
    id opts = [[NSClassFromString(@"PHFetchOptions") alloc] init];
    [opts setSortDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO]]];
    if ([opts respondsToSelector:@selector(setFetchLimit:)]) [opts setFetchLimit:300];
    id result = [NSClassFromString(@"PHAsset") fetchAssetsWithOptions:opts];
    NSMutableArray *arr = [NSMutableArray array];
    NSUInteger cnt = [result count];
    for (NSUInteger i = 0; i < cnt; i++) {
        id asset = [result objectAtIndex:i];
        PHAssetMediaType t = (PHAssetMediaType)[asset mediaType];
        if (t == PHAssetMediaTypeImage || t == PHAssetMediaTypeVideo) [arr addObject:asset];
    }
    _assets = arr;
    [_grid reloadData];
}

- (void)updateTitle {
    self.title = [NSString stringWithFormat:@"Фото и видео (%lu/%ld)", (unsigned long)_selectedAssets.count, (long)self.maxSelection];
    _doneItem.enabled = (_selectedAssets.count > 0);
    _doneItem.title = _selectedAssets.count > 0 ? [NSString stringWithFormat:@"Готово (%lu)", (unsigned long)_selectedAssets.count] : @"Готово";
}

- (void)cancelTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)doneTapped {
    if (_selectedAssets.count == 0) return;
    _doneItem.enabled = NO;
    self.title = @"Подготовка...";
    NSArray *picked = [_selectedAssets copy];
    id imgMgr = _imageManager;
    dispatch_group_t grp = dispatch_group_create();
    NSMutableArray *outFiles = [NSMutableArray array];
    NSLock *lock = [[NSLock alloc] init];

    for (NSUInteger idx = 0; idx < picked.count; idx++) {
        id asset = picked[idx];
        PHAssetMediaType t = (PHAssetMediaType)[asset mediaType];
        dispatch_group_enter(grp);
        if (t == PHAssetMediaTypeVideo) {
            id vOpts = [[NSClassFromString(@"PHVideoRequestOptions") alloc] init];
            [vOpts setNetworkAccessAllowed:YES];
            [imgMgr requestAVAssetForVideo:asset options:vOpts resultHandler:^(AVAsset *avAsset, AVAudioMix *mix, NSDictionary *info) {
                if ([avAsset isKindOfClass:[AVURLAsset class]]) {
                    NSURL *u = ((AVURLAsset *)avAsset).URL;
                    NSDictionary *attr = [[NSFileManager defaultManager] attributesOfItemAtPath:u.path error:nil];
                    XSOutgoingFile *f = [[XSOutgoingFile alloc] init];
                    f.filePath = u.path; f.name = u.lastPathComponent; f.sizeBytes = [attr[NSFileSize] longLongValue];
                    [lock lock]; [outFiles addObject:f]; [lock unlock];
                }
                dispatch_group_leave(grp);
            }];
        } else {
            id iOpts = [[NSClassFromString(@"PHImageRequestOptions") alloc] init];
            [iOpts setNetworkAccessAllowed:YES];
            [iOpts setDeliveryMode:PHImageRequestOptionsDeliveryModeHighQualityFormat];
            [imgMgr requestImageDataForAsset:asset options:iOpts resultHandler:^(NSData *imageData, NSString *dataUTI, UIImageOrientation orientation, NSDictionary *info) {
                if (imageData.length > 0) {
                    NSURL *fileUrl = info[@"PHImageFileURLKey"];
                    NSString *name = fileUrl.lastPathComponent;
                    if (name.length == 0) {
                        NSString *ext = ([dataUTI rangeOfString:@"png"].location != NSNotFound) ? @"png" : (([dataUTI rangeOfString:@"heic"].location != NSNotFound) ? @"heic" : @"jpg");
                        name = [NSString stringWithFormat:@"IMG_%ld_%lu.%@", (long)[[NSDate date] timeIntervalSince1970], (unsigned long)(idx + 1), ext];
                    }
                    NSString *tmpPath = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
                    [imageData writeToFile:tmpPath atomically:YES];
                    XSOutgoingFile *f = [[XSOutgoingFile alloc] init];
                    f.filePath = tmpPath; f.name = name; f.sizeBytes = (int64_t)imageData.length;
                    [lock lock]; [outFiles addObject:f]; [lock unlock];
                }
                dispatch_group_leave(grp);
            }];
        }
    }

    dispatch_group_notify(grp, dispatch_get_main_queue(), ^{
        [self dismissViewControllerAnimated:YES completion:^{
            if (self.onPickedFiles && outFiles.count > 0) self.onPickedFiles(outFiles);
        }];
    });
}

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s { return (NSInteger)_assets.count; }

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    XSPhotoGridCell *cell = [cv dequeueReusableCellWithReuseIdentifier:@"ph" forIndexPath:ip];
    id asset = _assets[ip.row];
    XSThemePalette *pal = XSCurrentPalette(self.view);
    NSUInteger selIdx = [_selectedAssets indexOfObject:asset];
    if (selIdx != NSNotFound) {
        cell.dimView.hidden = NO;
        cell.badgeLabel.backgroundColor = pal.accent;
        cell.badgeLabel.text = [NSString stringWithFormat:@"%lu", (unsigned long)(selIdx + 1)];
    } else {
        cell.dimView.hidden = YES;
        cell.badgeLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];
        cell.badgeLabel.text = @"";
    }
    PHAssetMediaType t = (PHAssetMediaType)[asset mediaType];
    if (t == PHAssetMediaTypeVideo) {
        NSTimeInterval dur = [asset duration];
        cell.videoLabel.hidden = NO;
        cell.videoLabel.text = [NSString stringWithFormat:@"%d:%02d", (int)dur / 60, (int)dur % 60];
    } else {
        cell.videoLabel.hidden = YES;
    }

    NSString *localId = [asset localIdentifier];
    cell.tag = ip.row;
    CGFloat sc = [UIScreen mainScreen].scale;
    CGSize targetSz = CGSizeMake(140 * sc, 140 * sc);
    [_imageManager requestImageForAsset:asset targetSize:targetSz contentMode:PHImageContentModeAspectFill options:nil resultHandler:^(UIImage *result, NSDictionary *info) {
        if (result && cell.tag == ip.row) cell.thumbView.image = result;
        (void)localId;
    }];
    return cell;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    id asset = _assets[ip.row];
    if ([_selectedAssets containsObject:asset]) {
        [_selectedAssets removeObject:asset];
    } else {
        if ((NSInteger)_selectedAssets.count >= self.maxSelection) {
            XSShowAlert(self, @"Лимит выбора", [NSString stringWithFormat:@"Можно выбрать не более %ld фото/видео за один раз.", (long)self.maxSelection]);
            return;
        }
        [_selectedAssets addObject:asset];
    }
    [self updateTitle];
    [cv reloadItemsAtIndexPaths:@[ip]];
}
@end