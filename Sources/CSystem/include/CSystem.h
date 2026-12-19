#ifndef CSYSTEM_H
#define CSYSTEM_H

#include <stdbool.h>
#include <stdint.h>

/// Highest network interface index in use, or 0 on failure.
int32_t cs_interface_count(void);

/// Reads the exact 64-bit byte counters of one network interface.
///
/// This uses the interface MIB on purpose. getifaddrs() and NET_RT_IFLIST2 give
/// ordinary processes counters that are rounded to 1 KB and wrap at 4 GB.
/// `name` must have room for 16 bytes. Returns false if the index is unused.
bool cs_interface_read(int32_t index, char *name, uint64_t *bytes_in, uint64_t *bytes_out);

#endif
