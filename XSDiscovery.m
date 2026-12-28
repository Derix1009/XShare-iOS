#import "XSDiscovery.h"
#import <arpa/inet.h>
#import <netinet/in.h>

static NSString * const XSServicePrefix = @"XShare-";
static NSString * const XSServiceType = @"_xshare._tcp.";
static NSString * const XSPairingVersion = @"3";

@interface XSDeviceDiscovery () <NSNetServiceDelegate, NSNetServiceBrowserDelegate>
@end

@implementation XSDeviceDiscovery {
    NSString *_deviceId, *_ownServiceName;
    NSNetService *_publishedService;
    NSNetServiceBrowser *_browser;
    NSMutableDictionary *_resolvingServices, *_devicesByEndpoint, *_endpointByServiceName;
    BOOL _started;
}
- (instancetype)initWithDeviceId:(NSString *)deviceId {
    if (self = [super init]) {
        _deviceId = [deviceId copy];
        _resolvingServices = [NSMutableDictionary dictionary];
        _devicesByEndpoint = [NSMutableDictionary dictionary];
        _endpointByServiceName = [NSMutableDictionary dictionary];
    }
    return self;
}
- (void)startWithPort:(NSInteger)port token:(NSString *)token {
    if (_started) return;
    _started = YES;
    NSString *model = [UIDevice currentDevice].model ?: @"iPhone";
    if (model.length > 20) model = [model substringToIndex:20];
    _ownServiceName = [NSString stringWithFormat:@"%@%@-%@", XSServicePrefix, model, _deviceId];

    _publishedService = [[NSNetService alloc] initWithDomain:@"local." type:XSServiceType name:_ownServiceName port:(int)port];
    NSDictionary *txt = @{
        @"token": [token dataUsingEncoding:NSUTF8StringEncoding],
        @"version": [XSPairingVersion dataUsingEncoding:NSUTF8StringEncoding]
    };
    [_publishedService setTXTRecordData:[NSNetService dataFromTXTRecordDictionary:txt]];
    _publishedService.delegate = self;
    [_publishedService publish];

    _browser = [[NSNetServiceBrowser alloc] init];
    _browser.delegate = self;
    [_browser searchForServicesOfType:XSServiceType inDomain:@"local."];
}
- (void)stop {
    if (!_started) return;
    _started = NO;
    [_browser stop]; _browser.delegate = nil; _browser = nil;
    [_publishedService stop]; _publishedService.delegate = nil; _publishedService = nil;
    for (NSNetService *s in _resolvingServices.allValues) { [s stop]; s.delegate = nil; }
    [_resolvingServices removeAllObjects];
    [_devicesByEndpoint removeAllObjects];
    [_endpointByServiceName removeAllObjects];
    [self publishSnapshot];
}
- (void)dealloc { [self stop]; }

- (void)publishSnapshot {
    NSArray *sorted = [_devicesByEndpoint.allValues sortedArrayUsingComparator:^NSComparisonResult(XSNearbyDevice *a, XSNearbyDevice *b) {
        return [a.name localizedCaseInsensitiveCompare:b.name];
    }];
    void (^cb)(NSArray *) = self.onDevicesChanged;
    if (cb) dispatch_async(dispatch_get_main_queue(), ^{ cb(sorted); });
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didFindService:(NSNetService *)service moreComing:(BOOL)moreComing {
    if (!_started || ![service.name hasPrefix:XSServicePrefix] || [service.name isEqualToString:_ownServiceName]) return;
    _resolvingServices[service.name] = service;
    service.delegate = self;
    [service resolveWithTimeout:5.0];
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didRemoveService:(NSNetService *)service moreComing:(BOOL)moreComing {
    [_resolvingServices removeObjectForKey:service.name];
    NSString *ep = _endpointByServiceName[service.name];
    if (ep) {
        [_endpointByServiceName removeObjectForKey:service.name];
        if (![_endpointByServiceName.allValues containsObject:ep]) {
            [_devicesByEndpoint removeObjectForKey:ep];
            [self publishSnapshot];
        }
    }
}
- (void)netServiceBrowser:(NSNetServiceBrowser *)browser didNotSearch:(NSDictionary *)errorDict {
    void (^errCb)(NSString *) = self.onError;
    if (errCb) dispatch_async(dispatch_get_main_queue(), ^{ errCb(@"Не удалось запустить поиск устройств в сети"); });
}
- (void)netServiceDidResolveAddress:(NSNetService *)sender {
    [_resolvingServices removeObjectForKey:sender.name];
    if (!_started || [sender.name isEqualToString:_ownServiceName] || !sender.TXTRecordData) return;
    NSDictionary *txt = [NSNetService dictionaryFromTXTRecordData:sender.TXTRecordData];
    NSString *ver = txt[@"version"] ? [[NSString alloc] initWithData:txt[@"version"] encoding:NSUTF8StringEncoding] : nil;
    NSString *tok = txt[@"token"] ? [[NSString alloc] initWithData:txt[@"token"] encoding:NSUTF8StringEncoding] : nil;
    if (![ver isEqualToString:XSPairingVersion] || tok.length != 64) return;

    NSString *ipv4 = nil;
    NSInteger port = sender.port;
    for (NSData *ad in sender.addresses) {
        if (ad.length < sizeof(struct sockaddr_in)) continue;
        const struct sockaddr *sa = (const struct sockaddr *)ad.bytes;
        if (sa->sa_family == AF_INET) {
            const struct sockaddr_in *sin = (const struct sockaddr_in *)sa;
            char buf[INET_ADDRSTRLEN] = {0};
            if (inet_ntop(AF_INET, &(sin->sin_addr), buf, sizeof(buf))) {
                ipv4 = [NSString stringWithUTF8String:buf];
                if (port <= 0) port = ntohs(sin->sin_port);
                break;
            }
        }
    }
    if (ipv4.length == 0 || port <= 0) return;

    XSNearbyDevice *dev = [[XSNearbyDevice alloc] init];
    dev.name = [sender.name substringFromIndex:XSServicePrefix.length];
    if (dev.name.length == 0) dev.name = @"XShare";
    dev.host = ipv4; dev.port = port; dev.token = tok;

    NSString *ep = [NSString stringWithFormat:@"%@:%ld", [ipv4 lowercaseString], (long)port];
    _endpointByServiceName[sender.name] = ep;
    _devicesByEndpoint[ep] = dev;
    [self publishSnapshot];
}
- (void)netService:(NSNetService *)sender didNotResolve:(NSDictionary *)errorDict {
    [_resolvingServices removeObjectForKey:sender.name];
}
@end