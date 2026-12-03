/*
 * bluefind ROOT TEXT [TEXT...]: every path under ROOT (one file system) whose name contains any TEXT, with its size
 * and mtime (UTC). iOS has no find. tools/bluesh.py run /usr/local/bin/bluefind ROOT TEXT...
 * bluesh splits arguments on spaces, so %20 in ROOT or TEXT stands for a space.
 *
 * Copyright (c) 2026 pixel3-ios. MIT licence.
 */
#include <dirent.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>

static dev_t dev;
static char **texts;
static int ntexts;

static void unspace(char *s)
{
	for (char *o = s;; s++, o++) {
		if (s[0] == '%' && s[1] == '2' && s[2] == '0') {
			*o = ' ';
			s += 2;
		} else if ((*o = *s) == '\0') {
			break;
		}
	}
}

static void walk(const char *p, const char *name)
{
	struct stat st;

	if (lstat(p, &st) != 0 || st.st_dev != dev) {
		return;
	}
	for (int i = 0; i < ntexts; i++) {
		if (strstr(name, texts[i]) != NULL) {
			char when[32];
			strftime(when, sizeof(when), "%Y-%m-%d %H:%M:%S", gmtime(&st.st_mtime));
			printf("%10lld %s %s%s\n", (long long)st.st_size, when, p, S_ISDIR(st.st_mode) ? "/" : "");
			break;
		}
	}
	if (!S_ISDIR(st.st_mode)) {
		return;
	}
	DIR *d = opendir(p);
	if (d == NULL) {
		return;
	}
	struct dirent *e;
	while ((e = readdir(d)) != NULL) {
		char q[2048];
		if (strcmp(e->d_name, ".") == 0 || strcmp(e->d_name, "..") == 0) {
			continue;
		}
		if (snprintf(q, sizeof(q), "%s/%s", p, e->d_name) < (int)sizeof(q)) {
			walk(q, e->d_name);
		}
	}
	closedir(d);
}

int main(int argc, char **argv)
{
	struct stat st;

	if (argc < 3) {
		fprintf(stderr, "usage: bluefind ROOT TEXT [TEXT...]\n");
		return 2;
	}
	for (int i = 1; i < argc; i++) {
		unspace(argv[i]);
	}
	if (lstat(argv[1], &st) != 0) {
		perror(argv[1]);
		return 1;
	}
	dev = st.st_dev;
	texts = argv + 2;
	ntexts = argc - 2;
	walk(argv[1], argv[1]);
	return 0;
}
