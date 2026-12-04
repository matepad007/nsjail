#define _GNU_SOURCE
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>
#ifndef AT_EMPTY_PATH
#define AT_EMPTY_PATH 0x1000
#endif
int main(void) {
	struct stat st;
	char buf[256];
	int fd = open("/etc/hostname", O_RDONLY);
	int dfd = open("/usr", O_RDONLY | O_DIRECTORY);
	int xfd = open("/bin/true", O_RDONLY);
	int p[2];
	pipe(p);
	syscall(SYS_newfstatat, fd, "", &st, AT_EMPTY_PATH);
	syscall(SYS_statx, dfd, "", AT_EMPTY_PATH, 0xfff, buf);
	syscall(SYS_faccessat2, fd, "", R_OK, AT_EMPTY_PATH);
	syscall(SYS_fchownat, fd, "", -1, -1, AT_EMPTY_PATH);
	syscall(SYS_newfstatat, AT_FDCWD, "", &st, AT_EMPTY_PATH);
	syscall(SYS_newfstatat, p[0], "", &st, AT_EMPTY_PATH);
	syscall(SYS_newfstatat, fd, "", &st, 0);
	char* argv[] = {"true", 0};
	char* envp[] = {0};
	syscall(SYS_execveat, xfd, "", argv, envp, AT_EMPTY_PATH);
	return 0;
}
