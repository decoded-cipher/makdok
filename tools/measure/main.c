// Compares the cost of running apps, using the kernel's own per-process counters.
// Usage: measure SECONDS NAME [NAME...]
// No admin rights needed, but it only sees processes of the current user.

#include <libproc.h>
#include <mach/mach_time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>
#include <unistd.h>

#define MAX_PIDS 8192

static double ns_per_tick;

static pid_t find(const char *name) {
    static pid_t pids[MAX_PIDS];
    int count = proc_listallpids(pids, sizeof pids);
    for (int i = 0; i < count; i++) {
        char found[2 * MAXCOMLEN + 1] = "";
        proc_name(pids[i], found, sizeof found);
        if (strcmp(found, name) == 0) return pids[i];
    }
    return 0;
}

static int usage(pid_t pid, struct rusage_info_v6 *out) {
    return pid > 0 ? proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)out) : -1;
}

static double cpu_seconds(const struct rusage_info_v6 *r) {
    return (double)(r->ri_user_time + r->ri_system_time) * ns_per_tick / 1e9;
}

int main(int argc, char **argv) {
    int seconds = argc > 2 ? atoi(argv[1]) : 0;
    if (seconds <= 0) {
        fprintf(stderr, "usage: measure SECONDS NAME [NAME...]\n");
        return 2;
    }
    mach_timebase_info_data_t timebase;
    mach_timebase_info(&timebase);
    ns_per_tick = (double)timebase.numer / timebase.denom;

    int count = argc - 2;
    pid_t *pids = calloc(count, sizeof *pids);
    struct rusage_info_v6 *before = calloc(count, sizeof *before);
    for (int i = 0; i < count; i++) {
        pids[i] = find(argv[i + 2]);
        if (usage(pids[i], &before[i]) != 0) pids[i] = 0;
    }
    uint64_t start = mach_absolute_time();
    sleep(seconds);
    double elapsed = (double)(mach_absolute_time() - start) * ns_per_tick / 1e9;

    time_t now = time(NULL);
    char stamp[32];
    strftime(stamp, sizeof stamp, "%Y-%m-%d %H:%M:%S", localtime(&now));
    printf("%-19s  %-10s %6s %8s %9s %9s %8s %9s %10s\n", "time", "app", "pid", "cpu %", "energy mW", "memory MB", "peak MB", "wakeups/s", "written KB");
    for (int i = 0; i < count; i++) {
        struct rusage_info_v6 after;
        if (pids[i] == 0 || usage(pids[i], &after) != 0) {
            printf("%-19s  %-10s not running\n", stamp, argv[i + 2]);
            continue;
        }
        printf("%-19s  %-10s %6d %8.3f %9.3f %9.1f %8.1f %9.2f %10.1f\n", stamp, argv[i + 2], pids[i],
               100 * (cpu_seconds(&after) - cpu_seconds(&before[i])) / elapsed,
               (double)(after.ri_energy_nj - before[i].ri_energy_nj) / 1e6 / elapsed,
               after.ri_phys_footprint / 1048576.0, after.ri_lifetime_max_phys_footprint / 1048576.0,
               (double)(after.ri_interrupt_wkups - before[i].ri_interrupt_wkups) / elapsed,
               (after.ri_diskio_byteswritten - before[i].ri_diskio_byteswritten) / 1024.0);
    }
    return 0;
}
