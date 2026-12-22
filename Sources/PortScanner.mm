#import "PortScanner.h"
#include <sys/socket.h>
#include <arpa/inet.h>
#include <fcntl.h>
#include <unistd.h>
#include <vector>
#include <string>

struct TargetPort {
    int port;
    const char *serviceName;
};

static bool is_port_open(const std::string &ip, int port, int timeoutMs) {
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) return false;

    int flags = fcntl(sock, F_GETFL, 0);
    fcntl(sock, F_SETFL, flags | O_NONBLOCK);

    struct sockaddr_in addr {};
    addr.sin_family = AF_INET;
    addr.sin_port = htons(port);
    if (inet_pton(AF_INET, ip.c_str(), &addr.sin_addr) <= 0) {
        close(sock);
        return false;
    }

    int res = connect(sock, (struct sockaddr *)&addr, sizeof(addr));
    if (res == 0) {
        close(sock);
        return true;
    }

    fd_set writeSet;
    FD_ZERO(&writeSet);
    FD_SET(sock, &writeSet);

    struct timeval tv {};
    tv.tv_sec = timeoutMs / 1000;
    tv.tv_usec = (timeoutMs % 1000) * 1000;

    bool isOpen = false;
    if (select(sock + 1, nullptr, &writeSet, nullptr, &tv) > 0) {
        int soError = 0;
        socklen_t len = sizeof(soError);
        getsockopt(sock, SOL_SOCKET, SO_ERROR, &soError, &len);
        if (soError == 0) {
            isOpen = true;
        }
    }

    close(sock);
    return isOpen;
}

@implementation PortScanner

+ (NSArray<NSString *> *)scanHost:(NSString *)ipAddress {
    std::string targetIp = [ipAddress UTF8String] ?: "";
    if (targetIp.empty()) return @[@"Неверный IP-адрес"];

    std::vector<TargetPort> ports = {
        {22, "SSH (Джейлбрейк / Терминал)"},
        {80, "HTTP Веб-сервер"},
        {443, "HTTPS Защищённый веб"},
        {5000, "AirPlay / UPnP"},
        {7000, "AirPlay Streaming"},
        {8080, "HTTP Proxy / Локальный сервер"},
        {49152, "iOS / macOS Служба"},
        {62078, "Apple Lockdownd (iPhone/iPad Sync)"}
    };

    NSMutableArray<NSString *> *results = [NSMutableArray array];
    for (const auto &item : ports) {
        if (is_port_open(targetIp, item.port, 300)) {
            NSString *entry = [NSString stringWithFormat:@"🟢 Порт %d — %s", item.port, item.serviceName];
            [results addObject:entry];
        }
    }

    if (results.count == 0) {
        [results addObject:@"⚪ Открытых портов из списка не найдено"];
    }
    return [results copy];
}

@end
