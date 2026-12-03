/*
 * bgrun SECS OUT PROGRAM [ARG...]: start PROGRAM detached (own session) with stdout and stderr to OUT, kill it
 * after SECS, and return at once. For capturing a stream (oslog -p biometrickitd) while bluesh runs other commands.
 */
#include <fcntl.h>
#include <signal.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	if (argc < 4)
		return 2;
	if (fork() != 0)
		return 0;
	setsid();
	/* let go of bluesh's pipes, or bluesh waits for them to close (as long as SECS, lc1/lc2) */
	int null = open("/dev/null", O_RDWR);
	dup2(null, 0);
	dup2(null, 1);
	dup2(null, 2);
	for (int i = 3; i < 256; i++) {
		if (i != null)
			close(i);
	}
	int fd = open(argv[2], O_WRONLY | O_CREAT | O_TRUNC, 0644);
	pid_t pid = fork();
	if (pid == 0) {
		dup2(fd, 1);
		dup2(fd, 2);
		open("/dev/null", O_RDONLY);
		execv(argv[3], argv + 3);
		_exit(127);
	}
	sleep(atoi(argv[1]));
	kill(pid, SIGTERM);
	sleep(1);
	kill(pid, SIGKILL);
	return 0;
}
