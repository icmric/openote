// Makes file checks, folder listings and opens slow under one folder, the way a
// cloud drive's virtual folder is (Google Drive, OneDrive): every path check
// waits. Linux only, for timing. Not part of the app.
//
//   gcc -shared -fPIC -O2 -o slowio.so slowio.c -ldl
//   SLOWIO_PREFIX=/path/to/notebooks SLOWIO_MS=60 LD_PRELOAD=./slowio.so openote
//
// Only calls that name a path under SLOWIO_PREFIX wait. Reads and writes on
// an already open file are left alone.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <dirent.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static void slow2(const char *fn, const char *path);
static void slow(const char *path) { slow2("?", path); }
static void slow2(const char *fn, const char *path) {
  static const char *prefix = 0;
  static long ms = -1;
  if (ms < 0) {
    prefix = getenv("SLOWIO_PREFIX");
    const char *m = getenv("SLOWIO_MS");
    ms = m ? atol(m) : 0;
  }
  if (!prefix || !path || ms <= 0) return;
  if (strncmp(path, prefix, strlen(prefix)) != 0) return;
  if (getenv("SLOWIO_LOG")) {
    FILE *f = fopen(getenv("SLOWIO_LOG"), "a");
    if (f) { struct timespec n; clock_gettime(CLOCK_MONOTONIC, &n); fprintf(f, "%ld %s %s\n", (n.tv_sec % 1000) * 1000 + n.tv_nsec / 1000000, fn, path); fclose(f); }
  }
  struct timespec t = {ms / 1000, (ms % 1000) * 1000000L};
  nanosleep(&t, 0);
}

#define REAL(name, type) \
  static type real = 0; \
  if (!real) real = (type)dlsym(RTLD_NEXT, name)

int stat(const char *p, struct stat *b) {
  typedef int (*f)(const char *, struct stat *);
  REAL("stat", f); slow2("stat", p); return real(p, b);
}
int stat64(const char *p, struct stat64 *b) {
  typedef int (*f)(const char *, struct stat64 *);
  REAL("stat64", f); slow2("stat64", p); return real(p, b);
}
int lstat(const char *p, struct stat *b) {
  typedef int (*f)(const char *, struct stat *);
  REAL("lstat", f); slow2("lstat", p); return real(p, b);
}
int lstat64(const char *p, struct stat64 *b) {
  typedef int (*f)(const char *, struct stat64 *);
  REAL("lstat64", f); slow2("lstat64", p); return real(p, b);
}
int access(const char *p, int m) {
  typedef int (*f)(const char *, int);
  REAL("access", f); slow2("access", p); return real(p, m);
}
DIR *opendir(const char *p) {
  typedef DIR *(*f)(const char *);
  REAL("opendir", f); slow2("opendir", p); return real(p);
}
int open(const char *p, int fl, ...) {
  typedef int (*f)(const char *, int, ...);
  REAL("open", f);
  mode_t m = 0;
  if (fl & (O_CREAT | O_TMPFILE)) { va_list a; va_start(a, fl); m = va_arg(a, mode_t); va_end(a); }
  slow2(__func__, p); return real(p, fl, m);
}
int open64(const char *p, int fl, ...) {
  typedef int (*f)(const char *, int, ...);
  REAL("open64", f);
  mode_t m = 0;
  if (fl & (O_CREAT | O_TMPFILE)) { va_list a; va_start(a, fl); m = va_arg(a, mode_t); va_end(a); }
  slow2(__func__, p); return real(p, fl, m);
}
