/* mcsend: send N UDP datagrams to a multicast group out of a given local
 * interface address. Test helper only. Usage: mcsend GROUP PORT IFADDR MSG N */
#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
int main(int c, char **v) {
    if (c != 6) { fprintf(stderr, "usage: mcsend GROUP PORT IFADDR MSG N\n"); return 2; }
    int s = socket(AF_INET, SOCK_DGRAM, 0); if (s < 0) { perror("socket"); return 1; }
    struct in_addr ifa; if (!inet_aton(v[3], &ifa)) return 2;
    if (setsockopt(s, IPPROTO_IP, IP_MULTICAST_IF, &ifa, sizeof ifa)) { perror("IP_MULTICAST_IF"); return 1; }
    unsigned char ttl = 4; setsockopt(s, IPPROTO_IP, IP_MULTICAST_TTL, &ttl, sizeof ttl);
    struct sockaddr_in d = { .sin_family = AF_INET, .sin_port = htons(atoi(v[2])) };
    if (!inet_aton(v[1], &d.sin_addr)) return 2;
    for (int i = 0; i < atoi(v[5]); i++) {
        char b[256]; int n = snprintf(b, sizeof b, "%s-%d", v[4], i);
        if (sendto(s, b, n, 0, (struct sockaddr *)&d, sizeof d) < 0) { perror("sendto"); return 1; }
        usleep(200000);
    }
    puts("sent"); return 0;
}
