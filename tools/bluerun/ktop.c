/*
 * ktop: which threads of a process use the CPU, by thread (kernel_task included: no task port needed).
 * Reads every thread's user + system time through proc_pidinfo by thread id (PROC_PIDLISTTHREADIDS,
 * PROC_PIDTHREADID64INFO; for kernel_task the handle flavours come back zeroed)
 * twice, SECONDS apart (default 5), and prints the busiest: CPU % of one core, run state, priority, name.
 *
 *   tools/bluesh.py run -t 30 /usr/local/bin/ktop [PID [SECONDS [COUNT]]]     default pid 0, 5 s, 12 threads
 *
 * Copyright (c) 2026 pixel3-ios. MIT licence.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

/* libproc and sys/proc_info.h are not in the iPhoneOS SDK */
struct proc_threadinfo {
	uint64_t pth_user_time, pth_system_time;        /* ns */
	int32_t pth_cpu_usage, pth_policy, pth_run_state, pth_flags, pth_sleep_time, pth_curpri, pth_priority,
	    pth_maxpriority;
	char pth_name[64];
};
#define PROC_PIDLISTTHREADIDS 28
#define PROC_PIDTHREADID64INFO 15
int proc_pidinfo(int pid, int flavor, uint64_t arg, void *buffer, int buffersize);

#define MAXT 4096
struct t {
	uint64_t id, ns;
	struct proc_threadinfo info;
};

static int
take(int pid, struct t *out)
{
	static uint64_t ids[MAXT];
	int n = proc_pidinfo(pid, PROC_PIDLISTTHREADIDS, 0, ids, sizeof(ids)) / (int)sizeof(ids[0]);

	for (int i = 0; i < n; i++) {
		out[i].id = ids[i];
		if (proc_pidinfo(pid, PROC_PIDTHREADID64INFO, ids[i], &out[i].info, sizeof(out[i].info)) <= 0) {
			memset(&out[i].info, 0, sizeof(out[i].info));
		}
		out[i].ns = out[i].info.pth_user_time + out[i].info.pth_system_time;
	}
	return n < 0 ? 0 : n;
}

static int
busiest(const void *a, const void *b)
{
	uint64_t x = ((const struct t *)a)->ns, y = ((const struct t *)b)->ns;

	return x < y ? 1 : x > y ? -1 : 0;
}

int
main(int argc, char **argv)
{
	int pid = argc > 1 ? atoi(argv[1]) : 0, secs = argc > 2 ? atoi(argv[2]) : 5, count = argc > 3 ? atoi(argv[3]) : 12;
	static struct t a[MAXT], b[MAXT];
	int na = take(pid, a), nb;
	static const char *state[] = { "?", "run", "stop", "wait", "unint", "halt" };

	if (na == 0) {
		printf("ktop: no threads for pid %d\n", pid);
		return 1;
	}
	sleep((unsigned)secs);
	nb = take(pid, b);
	for (int i = 0; i < nb; i++) {          /* b[i].ns becomes the time used in the window */
		uint64_t before = 0;
		for (int j = 0; j < na; j++) {
			if (a[j].id == b[i].id) {
				before = a[j].ns;
				break;
			}
		}
		b[i].ns -= before;
	}
	qsort(b, (size_t)nb, sizeof(b[0]), busiest);
	printf("ktop: pid %d, %d threads, %d s\n  %%core  state  pri  thread             name\n", pid, nb, secs);
	for (int i = 0; i < nb && i < count; i++) {
		int s = b[i].info.pth_run_state;
		printf("%7.1f  %-5s  %3d  %-18llu %s\n", b[i].ns / (secs * 1e7), s >= 1 && s <= 5 ? state[s] : "?",
		    b[i].info.pth_curpri, (unsigned long long)b[i].id, b[i].info.pth_name);
	}
	return 0;
}
