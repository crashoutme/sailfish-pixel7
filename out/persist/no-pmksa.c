/* LD_PRELOAD for wpa_supplicant only. The Pixel's bcmdhd driver can panic the kernel when asked to
 * set, delete or flush cached keys (PMKSA). Turn those requests into an unknown command, which the
 * kernel answers with "not supported". Caching only speeds up reconnects. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <sys/socket.h>
#include <linux/netlink.h>
#include <linux/genetlink.h>
#include <linux/nl80211.h>

ssize_t sendmsg(int fd, const struct msghdr *msg, int flags)
{
    static ssize_t (*real)(int, const struct msghdr *, int);
    if (!real)
        real = (ssize_t (*)(int, const struct msghdr *, int))dlsym(RTLD_NEXT, "sendmsg");
    int proto = -1;
    socklen_t len = sizeof(proto);
    if (!getsockopt(fd, SOL_SOCKET, SO_PROTOCOL, &proto, &len) && proto == NETLINK_GENERIC &&
        msg && msg->msg_iovlen && msg->msg_iov[0].iov_len >= NLMSG_HDRLEN + GENL_HDRLEN) {
        struct nlmsghdr *n = msg->msg_iov[0].iov_base;
        struct genlmsghdr *g = NLMSG_DATA(n);
        if (n->nlmsg_type > GENL_ID_CTRL &&
            (g->cmd == NL80211_CMD_SET_PMKSA || g->cmd == NL80211_CMD_DEL_PMKSA ||
             g->cmd == NL80211_CMD_FLUSH_PMKSA))
            g->cmd = NL80211_CMD_UNSPEC;
    }
    return real(fd, msg, flags);
}
