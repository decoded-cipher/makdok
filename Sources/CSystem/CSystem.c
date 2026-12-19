#include "CSystem.h"

#include <string.h>
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/sysctl.h>
#include <net/if.h>
#include <net/if_mib.h>

int32_t cs_interface_count(void) {
    int mib[5] = {CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_SYSTEM, IFMIB_IFCOUNT};
    int count = 0;
    size_t size = sizeof count;
    return sysctl(mib, 5, &count, &size, NULL, 0) == 0 ? count : 0;
}

bool cs_interface_read(int32_t index, char *name, uint64_t *bytes_in, uint64_t *bytes_out) {
    int mib[6] = {CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, index, IFDATA_GENERAL};
    struct ifmibdata data;
    size_t size = sizeof data;
    if (sysctl(mib, 6, &data, &size, NULL, 0) != 0) {
        return false;
    }
    strlcpy(name, data.ifmd_name, IFNAMSIZ);
    *bytes_in = data.ifmd_data.ifi_ibytes;
    *bytes_out = data.ifmd_data.ifi_obytes;
    return true;
}
