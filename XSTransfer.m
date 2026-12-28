#import "XSTransfer.h"
#import <arpa/inet.h>
#import <errno.h>
#import <fcntl.h>
#import <ifaddrs.h>
#import <libkern/OSByteOrder.h>
#import <net/if.h>
#import <netinet/in.h>
#import <Security/Security.h>
#import <sys/socket.h>
#import <sys/stat.h>
#import <sys/time.h>
#import <unistd.h>

static const int32_t XSProtocolMagic = 0x58534832;
static const int32_t XSReqFileTransfer = 1;
static const int32_t XSReqChatMessage = 2;
static const int64_t XSMaxFileSizeBytes = 50LL * 1024 * 1024 * 1024;
static const int64_t XSMaxTotalSizeBytes = 100LL * 1024 * 1024 * 1024;
static const int XSMaxFileCount = 100;
static const size_t XSCopyBufferSize = 64 * 1024;

static BOOL XSReadExact(int fd, void *buf, size_t len) {
    uint8_t *ptr = (uint8_t *)buf; size_t total = 0;
    while (total < len) {
        ssize_t n = recv(fd, ptr + total, len - total, 0);
        if (n <= 0) { if (n < 0 && errno == EINTR) continue; return NO; }
        total += (size_t)n;
    }
    return YES;
}
static BOOL XSWriteExact(int fd, const void *buf, size_t len) {
    const uint8_t *ptr = (const uint8_t *)buf; size_t total = 0;
    while (total < len) {
        ssize_t n = send(fd, ptr + total, len - total, 0);
        if (n <= 0) { if (n < 0 && errno == EINTR) continue; return NO; }
        total += (size_t)n;
    }
    return YES;
}
static BOOL XSReadInt32(int fd, int32_t *v) { uint32_t n = 0; if (!XSReadExact(fd, &n, 4)) return NO; *v = (int32_t)OSSwapBigToHostInt32(n); return YES; }
static BOOL XSWriteInt32(int fd, int32_t v) { uint32_t n = OSSwapHostToBigInt32((uint32_t)v); return XSWriteExact(fd, &n, 4); }
static BOOL XSReadInt64(int fd, int64_t *v) { uint64_t n = 0; if (!XSReadExact(fd, &n, 8)) return NO; *v = (int64_t)OSSwapBigToHostInt64(n); return YES; }
static BOOL XSWriteInt64(int fd, int64_t v) { uint64_t n = OSSwapHostToBigInt64((uint64_t)v); return XSWriteExact(fd, &n, 8); }
static BOOL XSReadBool(int fd, BOOL *v) { uint8_t b = 0; if (!XSReadExact(fd, &b, 1)) return NO; *v = (b != 0); return YES; }
static BOOL XSWriteBool(int fd, BOOL v) { uint8_t b = v ? 1 : 0; return XSWriteExact(fd, &b, 1); }

static BOOL XSReadJavaUTF(int fd, NSString **outStr) {
    uint16_t netLen = 0;
    if (!XSReadExact(fd, &netLen, 2)) return NO;
    uint16_t len = OSSwapBigToHostInt16(netLen);
    if (len == 0) { *outStr = @""; return YES; }
    uint8_t *buf = (uint8_t *)malloc(len);
    if (!buf) return NO;
    if (!XSReadExact(fd, buf, len)) { free(buf); return NO; }
    NSString *str = [[NSString alloc] initWithBytes:buf length:len encoding:NSUTF8StringEncoding];
    if (!str) {
        NSMutableData *utf16 = [NSMutableData dataWithCapacity:len * 2];
        for (size_t i = 0; i < len;) {
            uint8_t c = buf[i]; unichar u = '?';
            if ((c & 0x80) == 0) { u = c; i += 1; }
            else if ((c & 0xE0) == 0xC0 && i + 1 < len) { u = (unichar)(((c & 0x1F) << 6) | (buf[i+1] & 0x3F)); i += 2; }
            else if ((c & 0xF0) == 0xE0 && i + 2 < len) { u = (unichar)(((c & 0x0F) << 12) | ((buf[i+1] & 0x3F) << 6) | (buf[i+2] & 0x3F)); i += 3; }
            else { i += 1; }
            [utf16 appendBytes:&u length:2];
        }
        str = [[NSString alloc] initWithData:utf16 encoding:NSUTF16LittleEndianStringEncoding] ?: @"";
    }
    free(buf); *outStr = str;
    return YES;
}
static BOOL XSWriteJavaUTF(int fd, NSString *str) {
    NSData *data = [str ?: @"" dataUsingEncoding:NSUTF8StringEncoding];
    if (data.length > 65535) return NO;
    uint16_t netLen = OSSwapHostToBigInt16((uint16_t)data.length);
    if (!XSWriteExact(fd, &netLen, 2)) return NO;
    return data.length == 0 ? YES : XSWriteExact(fd, data.bytes, data.length);
}
static void XSConfigureSocket(int fd, int sec) {
    int yes = 1; setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, sizeof(yes));
    struct timeval tv = {sec, 0};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
}
static int XSConnectToHost(NSString *host, NSInteger port, int timeoutSec) {
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    XSConfigureSocket(fd, timeoutSec);
    struct sockaddr_in addr; memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET; addr.sin_port = htons((uint16_t)port);
    if (inet_pton(AF_INET, [host UTF8String], &addr.sin_addr) != 1) { close(fd); return -1; }
    int flags = fcntl(fd, F_GETFL, 0);
    fcntl(fd, F_SETFL, flags | O_NONBLOCK);
    int res = connect(fd, (struct sockaddr *)&addr, sizeof(addr));
    if (res < 0 && errno != EINPROGRESS) { close(fd); return -1; }
    if (res != 0) {
        fd_set wfds; FD_ZERO(&wfds); FD_SET(fd, &wfds);
        struct timeval tv = {timeoutSec, 0};
        if (select(fd + 1, NULL, &wfds, NULL, &tv) <= 0) { close(fd); return -1; }
        int soErr = 0; socklen_t errLen = sizeof(soErr);
        getsockopt(fd, SOL_SOCKET, SO_ERROR, &soErr, &errLen);
        if (soErr != 0) { close(fd); return -1; }
    }
    fcntl(fd, F_SETFL, flags);
    XSConfigureSocket(fd, 120);
    return fd;
}
static NSString *XSGenerateHexToken64(void) {
    uint8_t bytes[32];
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof(bytes), bytes) != errSecSuccess) {
        for (int i = 0; i < 32; i++) bytes[i] = (uint8_t)arc4random_uniform(256);
    }
    NSMutableString *hex = [NSMutableString stringWithCapacity:64];
    for (int i = 0; i < 32; i++) [hex appendFormat:@"%02x", bytes[i]];
    return hex;
}
static NSString *XSCreateUniqueFilePath(NSString *dir, NSString *originalName) {
    NSString *safe = XSSafeFileName(originalName);
    NSString *ext = [safe pathExtension], *stem = [safe stringByDeletingPathExtension];
    NSString *cand = [dir stringByAppendingPathComponent:safe];
    NSFileManager *fm = [NSFileManager defaultManager];
    int suffix = 1;
    while ([fm fileExistsAtPath:cand]) {
        NSString *next = ext.length > 0 ? [NSString stringWithFormat:@"%@ (%d).%@", stem, suffix, ext] : [NSString stringWithFormat:@"%@ (%d)", stem, suffix];
        cand = [dir stringByAppendingPathComponent:next];
        suffix++;
    }
    return cand;
}

@interface XSPendingOffer : NSObject
- (void)decide:(BOOL)accepted;
- (BOOL)awaitWithTimeoutSeconds:(NSTimeInterval)seconds;
@end
@implementation XSPendingOffer { NSCondition *_cond; BOOL _decided, _accepted; }
- (instancetype)init { if (self = [super init]) _cond = [[NSCondition alloc] init]; return self; }
- (void)decide:(BOOL)accepted {
    [_cond lock];
    if (!_decided) { _decided = YES; _accepted = accepted; [_cond broadcast]; }
    [_cond unlock];
}
- (BOOL)awaitWithTimeoutSeconds:(NSTimeInterval)seconds {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
    [_cond lock];
    while (!_decided) { if (![_cond waitUntilDate:deadline]) break; }
    BOOL res = _decided && _accepted;
    [_cond unlock];
    return res;
}
@end

@implementation XSTransferServer {
    int _listenFd, _activeClientFd;
    BOOL _stopping, _handlingTransfer;
    NSString *_pairingToken;
    NSMutableDictionary *_pendingOffers;
    NSLock *_lock;
}
- (instancetype)init {
    if (self = [super init]) {
        _listenFd = -1; _activeClientFd = -1;
        _pendingOffers = [NSMutableDictionary dictionary];
        _lock = [[NSLock alloc] init];
    }
    return self;
}
- (void)dealloc { [self stop]; }

+ (NSString *)localWifiIPv4Address {
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) != 0) return nil;
    NSString *wifiIp = nil, *hotspotIp = nil, *fallbackIp = nil;
    for (struct ifaddrs *ifa = interfaces; ifa != NULL; ifa = ifa->ifa_next) {
        if (!ifa->ifa_addr || ifa->ifa_addr->sa_family != AF_INET) continue;
        if (!(ifa->ifa_flags & IFF_UP) || (ifa->ifa_flags & IFF_LOOPBACK)) continue;
        NSString *ifName = [NSString stringWithUTF8String:ifa->ifa_name];
        if ([ifName hasPrefix:@"pdp_ip"]) continue;
        const struct sockaddr_in *sin = (const struct sockaddr_in *)ifa->ifa_addr;
        char buf[INET_ADDRSTRLEN] = {0};
        if (!inet_ntop(AF_INET, &(sin->sin_addr), buf, sizeof(buf))) continue;
        NSString *ip = [NSString stringWithUTF8String:buf];
        if ([ip hasPrefix:@"169.254."] || [ip isEqualToString:@"0.0.0.0"]) continue;
        if ([ifName isEqualToString:@"en0"]) wifiIp = ip;
        else if ([ifName isEqualToString:@"bridge100"]) hotspotIp = ip;
        else if (!fallbackIp) fallbackIp = ip;
    }
    freeifaddrs(interfaces);
    return wifiIp ?: (hotspotIp ?: fallbackIp);
}

- (XSPairingInvitation *)startWithError:(NSError **)error {
    NSString *host = [XSTransferServer localWifiIPv4Address];
    if (!host) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:2 userInfo:@{NSLocalizedDescriptionKey: @"Подключитесь к Wi-Fi сети"}];
        return nil;
    }
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:3 userInfo:@{NSLocalizedDescriptionKey: @"Ошибка сокета"}];
        return nil;
    }
    int yes = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof(yes));
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, sizeof(yes));
    struct sockaddr_in addr; memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET; addr.sin_addr.s_addr = htonl(INADDR_ANY); addr.sin_port = 0;
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 8) != 0) {
        close(fd);
        if (error) *error = [NSError errorWithDomain:@"XShare" code:4 userInfo:@{NSLocalizedDescriptionKey: @"Не удалось запустить сервер"}];
        return nil;
    }
    struct sockaddr_in boundAddr; socklen_t addrLen = sizeof(boundAddr);
    getsockname(fd, (struct sockaddr *)&boundAddr, &addrLen);
    _pairingToken = XSGenerateHexToken64();
    _listenFd = fd; _stopping = NO;
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{ [self acceptLoop]; });

    XSPairingInvitation *inv = [[XSPairingInvitation alloc] init];
    inv.host = host; inv.port = ntohs(boundAddr.sin_port); inv.token = _pairingToken; inv.deviceName = XSDeviceDisplayName();
    return inv;
}

- (void)stop {
    _stopping = YES;
    [_lock lock];
    int lfd = _listenFd; _listenFd = -1;
    int cfd = _activeClientFd; _activeClientFd = -1;
    NSArray *offers = [_pendingOffers.allValues copy];
    [_pendingOffers removeAllObjects];
    [_lock unlock];
    if (cfd >= 0) { shutdown(cfd, SHUT_RDWR); close(cfd); }
    if (lfd >= 0) { shutdown(lfd, SHUT_RDWR); close(lfd); }
    for (XSPendingOffer *o in offers) [o decide:NO];
}

- (void)respondToOffer:(NSString *)transferId accepted:(BOOL)accepted {
    [_lock lock]; XSPendingOffer *o = _pendingOffers[transferId]; [_lock unlock];
    [o decide:accepted];
}
- (void)postError:(NSString *)msg {
    void (^cb)(NSString *) = self.onError;
    if (cb) dispatch_async(dispatch_get_main_queue(), ^{ cb(msg); });
}

- (void)acceptLoop {
    while (!_stopping) {
        [_lock lock]; int lfd = _listenFd; [_lock unlock];
        if (lfd < 0) break;
        struct sockaddr_in cAddr; socklen_t len = sizeof(cAddr);
        int cfd = accept(lfd, (struct sockaddr *)&cAddr, &len);
        if (cfd < 0) { if (_stopping) break; if (errno == EINTR) continue; break; }
        [_lock lock];
        BOOL busy = _handlingTransfer || _stopping;
        if (!busy) _handlingTransfer = YES;
        [_lock unlock];
        if (busy) { close(cfd); continue; }
        char ipBuf[INET_ADDRSTRLEN] = {0};
        inet_ntop(AF_INET, &(cAddr.sin_addr), ipBuf, sizeof(ipBuf));
        NSString *peerHost = [NSString stringWithUTF8String:ipBuf] ?: @"";
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            [self handleClientFd:cfd peerHost:peerHost];
            [_lock lock]; _handlingTransfer = NO; [_lock unlock];
        });
    }
}

- (void)handleClientFd:(int)fd peerHost:(NSString *)peerHost {
    [_lock lock]; _activeClientFd = fd; [_lock unlock];
    XSConfigureSocket(fd, 120);

    int32_t magic = 0; NSString *token = nil;
    if (!XSReadInt32(fd, &magic) || magic != XSProtocolMagic || !XSReadJavaUTF(fd, &token)) {
        [self postError:@"Неизвестный формат передачи"]; goto cleanup;
    }
    if (![token isEqualToString:_pairingToken] || _stopping) {
        XSWriteBool(fd, NO); XSWriteJavaUTF(fd, @"QR-код недействителен или устарел"); goto cleanup;
    }
    int32_t reqType = 0;
    if (!XSReadInt32(fd, &reqType)) goto cleanup;

    if (reqType == XSReqChatMessage) {
        NSString *sender = nil, *text = nil;
        if (!XSReadJavaUTF(fd, &sender) || !XSReadJavaUTF(fd, &text)) goto cleanup;
        text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length == 0 || (NSInteger)text.length > XSMaxChatMessageLength) {
            XSWriteBool(fd, NO); XSWriteJavaUTF(fd, @"Некорректное сообщение"); goto cleanup;
        }
        if (sender.length > 100) sender = [sender substringToIndex:100];
        XSWriteBool(fd, YES); XSWriteJavaUTF(fd, @"Сообщение доставлено");
        XSChatMessage *msg = [[XSChatMessage alloc] init];
        msg.peerHost = peerHost; msg.peerName = sender.length > 0 ? sender : peerHost;
        msg.text = text; msg.outgoing = NO; msg.timestamp = [NSDate date];
        void (^cb)(XSChatMessage *) = self.onIncomingChat;
        if (cb) dispatch_async(dispatch_get_main_queue(), ^{ cb(msg); });
        goto cleanup;
    }
    if (reqType != XSReqFileTransfer) { [self postError:@"Неизвестный запрос"]; goto cleanup; }

    NSString *sender = nil; int32_t fileCount = 0;
    if (!XSReadJavaUTF(fd, &sender) || !XSReadInt32(fd, &fileCount)) goto cleanup;
    if (sender.length > 100) sender = [sender substringToIndex:100];
    if (fileCount < 1 || fileCount > XSMaxFileCount) { [self postError:@"Неверное число файлов"]; goto cleanup; }

    NSMutableArray *files = [NSMutableArray arrayWithCapacity:fileCount];
    int64_t totalBytes = 0;
    for (int32_t i = 0; i < fileCount; i++) {
        NSString *rawName = nil; int64_t size = 0;
        if (!XSReadJavaUTF(fd, &rawName) || !XSReadInt64(fd, &size)) goto cleanup;
        if (size < 0 || size > XSMaxFileSizeBytes) { [self postError:@"Недопустимый размер файла"]; goto cleanup; }
        totalBytes += size;
        if (totalBytes > XSMaxTotalSizeBytes) { [self postError:@"Размер передачи слишком велик"]; goto cleanup; }
        XSTransferFileInfo *info = [[XSTransferFileInfo alloc] init];
        info.name = XSSafeFileName(rawName); info.sizeBytes = size;
        [files addObject:info];
    }

    NSString *offerId = [[NSUUID UUID] UUIDString];
    XSPendingOffer *offer = [[XSPendingOffer alloc] init];
    [_lock lock]; _pendingOffers[offerId] = offer; [_lock unlock];

    XSIncomingTransfer *incoming = [[XSIncomingTransfer alloc] init];
    incoming.transferId = offerId; incoming.senderName = sender.length > 0 ? sender : peerHost; incoming.files = files;
    void (^offerCb)(XSIncomingTransfer *) = self.onIncomingTransfer;
    if (offerCb && !_stopping) dispatch_async(dispatch_get_main_queue(), ^{ offerCb(incoming); });
    else [offer decide:NO];

    BOOL accepted = [offer awaitWithTimeoutSeconds:120.0];
    [_lock lock]; [_pendingOffers removeObjectForKey:offerId]; [_lock unlock];
    if (!XSWriteBool(fd, accepted) || !accepted) {
        void (^compCb)(NSString *, BOOL) = self.onComplete;
        if (compCb) dispatch_async(dispatch_get_main_queue(), ^{ compCb(@"Передача отклонена", NO); });
        goto cleanup;
    }

    NSString *destDir = XSReceivedDirectoryPath();
    uint8_t *buf = (uint8_t *)malloc(XSCopyBufferSize);
    int64_t completedBytes = 0; NSTimeInterval lastReport = 0;
    for (XSTransferFileInfo *file in files) {
        NSString *destPath = XSCreateUniqueFilePath(destDir, file.name);
        int outFd = open([destPath fileSystemRepresentation], O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (outFd < 0) { free(buf); [self postError:@"Не удалось создать файл"]; goto cleanup; }
        int64_t remaining = file.sizeBytes; BOOL ok = YES;
        while (remaining > 0) {
            ssize_t n = recv(fd, buf, (size_t)MIN((int64_t)XSCopyBufferSize, remaining), 0);
            if (n <= 0) { if (n < 0 && errno == EINTR) continue; ok = NO; break; }
            for (size_t wOff = 0; wOff < (size_t)n;) {
                ssize_t w = write(outFd, buf + wOff, (size_t)n - wOff);
                if (w <= 0) { ok = NO; break; }
                wOff += (size_t)w;
            }
            if (!ok) break;
            remaining -= n; completedBytes += n;
            NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
            if (now - lastReport >= 0.12 || remaining == 0) {
                lastReport = now;
                XSTransferProgress *p = [[XSTransferProgress alloc] init];
                p.direction = @"Получение"; p.completedBytes = completedBytes; p.totalBytes = totalBytes; p.currentFile = file.name;
                void (^pCb)(XSTransferProgress *) = self.onProgress;
                if (pCb) dispatch_async(dispatch_get_main_queue(), ^{ pCb(p); });
            }
        }
        close(outFd);
        if (!ok) { unlink([destPath fileSystemRepresentation]); free(buf); [self postError:@"Разрыв соединения при приёме"]; goto cleanup; }
        XSWriteBool(fd, YES);
        XSWriteJavaUTF(fd, [NSString stringWithFormat:@"XShare/%@", [destPath lastPathComponent]]);
    }
    free(buf);
    {
        void (^compCb)(NSString *, BOOL) = self.onComplete;
        if (compCb) dispatch_async(dispatch_get_main_queue(), ^{ compCb(@"Файлы сохранены в XShare", YES); });
    }
cleanup:
    [_lock lock]; if (_activeClientFd == fd) _activeClientFd = -1; [_lock unlock];
    close(fd);
}

+ (BOOL)sendChatMessage:(NSString *)message senderName:(NSString *)senderName toDevice:(XSNearbyDevice *)device error:(NSError **)error {
    NSString *trimmed = [message stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0 || (NSInteger)trimmed.length > XSMaxChatMessageLength) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:10 userInfo:@{NSLocalizedDescriptionKey: @"Некорректное сообщение"}];
        return NO;
    }
    int fd = XSConnectToHost(device.host, device.port, 10);
    if (fd < 0) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:11 userInfo:@{NSLocalizedDescriptionKey: @"Не удалось подключиться"}];
        return NO;
    }
    NSString *cs = senderName.length > 100 ? [senderName substringToIndex:100] : senderName;
    BOOL ok = XSWriteInt32(fd, XSProtocolMagic) && XSWriteJavaUTF(fd, device.token) &&
              XSWriteInt32(fd, XSReqChatMessage) && XSWriteJavaUTF(fd, cs) && XSWriteJavaUTF(fd, trimmed);
    BOOL acc = NO; NSString *rep = nil;
    if (ok && XSReadBool(fd, &acc)) XSReadJavaUTF(fd, &rep);
    close(fd);
    if (!ok || !acc) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:12 userInfo:@{NSLocalizedDescriptionKey: rep ?: @"Ошибка отправки"}];
        return NO;
    }
    return YES;
}

+ (BOOL)sendFiles:(NSArray *)files senderName:(NSString *)senderName toDevice:(XSNearbyDevice *)device onProgress:(void (^)(XSTransferProgress *))onProgress error:(NSError **)error {
    if (files.count == 0 || files.count > XSMaxFileCount) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:20 userInfo:@{NSLocalizedDescriptionKey: @"Неверное число файлов"}];
        return NO;
    }
    int64_t totalBytes = 0; for (XSOutgoingFile *f in files) totalBytes += f.sizeBytes;
    int fd = XSConnectToHost(device.host, device.port, 10);
    if (fd < 0) {
        if (error) *error = [NSError errorWithDomain:@"XShare" code:22 userInfo:@{NSLocalizedDescriptionKey: @"Устройство не принимает соединение. Откройте «Получить» на получателе."}];
        return NO;
    }
    NSString *cs = senderName.length > 100 ? [senderName substringToIndex:100] : senderName;
    BOOL ok = XSWriteInt32(fd, XSProtocolMagic) && XSWriteJavaUTF(fd, device.token) &&
              XSWriteInt32(fd, XSReqFileTransfer) && XSWriteJavaUTF(fd, cs) && XSWriteInt32(fd, (int32_t)files.count);
    for (XSOutgoingFile *f in files) {
        if (!ok) break;
        ok = XSWriteJavaUTF(fd, XSSafeFileName(f.name)) && XSWriteInt64(fd, f.sizeBytes);
    }
    BOOL acc = NO;
    if (!ok || !XSReadBool(fd, &acc)) { close(fd); if (error) *error = [NSError errorWithDomain:@"XShare" code:23 userInfo:@{NSLocalizedDescriptionKey: @"Ошибка рукопожатия"}]; return NO; }
    if (!acc) {
        NSString *r = nil; XSReadJavaUTF(fd, &r); close(fd);
        if (error) *error = [NSError errorWithDomain:@"XShare" code:24 userInfo:@{NSLocalizedDescriptionKey: r ?: @"Получатель отклонил передачу"}];
        return NO;
    }
    uint8_t *buf = (uint8_t *)malloc(XSCopyBufferSize);
    int64_t completedBytes = 0; NSTimeInterval lastReport = 0;
    for (XSOutgoingFile *f in files) {
        int inFd = open([f.filePath fileSystemRepresentation], O_RDONLY);
        if (inFd < 0) { free(buf); close(fd); if (error) *error = [NSError errorWithDomain:@"XShare" code:25 userInfo:@{NSLocalizedDescriptionKey: @"Не удалось открыть файл"}]; return NO; }
        int64_t rem = f.sizeBytes;
        while (rem > 0) {
            ssize_t n = read(inFd, buf, (size_t)MIN((int64_t)XSCopyBufferSize, rem));
            if (n <= 0) { if (n < 0 && errno == EINTR) continue; ok = NO; break; }
            if (!XSWriteExact(fd, buf, (size_t)n)) { ok = NO; break; }
            rem -= n; completedBytes += n;
            NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
            if (onProgress && (now - lastReport >= 0.12 || rem == 0)) {
                lastReport = now;
                XSTransferProgress *p = [[XSTransferProgress alloc] init];
                p.direction = @"Отправка"; p.completedBytes = completedBytes; p.totalBytes = totalBytes; p.currentFile = f.name;
                dispatch_async(dispatch_get_main_queue(), ^{ onProgress(p); });
            }
        }
        close(inFd);
        if (!ok) { free(buf); close(fd); if (error) *error = [NSError errorWithDomain:@"XShare" code:26 userInfo:@{NSLocalizedDescriptionKey: @"Обрыв соединения"}]; return NO; }
        BOOL saved = NO; NSString *dest = nil;
        if (!XSReadBool(fd, &saved) || !saved) { free(buf); close(fd); if (error) *error = [NSError errorWithDomain:@"XShare" code:27 userInfo:@{NSLocalizedDescriptionKey: @"Ошибка сохранения у получателя"}]; return NO; }
        XSReadJavaUTF(fd, &dest);
    }
    free(buf); close(fd);
    return YES;
}
@end