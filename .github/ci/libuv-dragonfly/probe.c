/* Same attributes as uv__spawn_set_posix_spawn_attrs() with flags 0. */
#include <errno.h>
#include <signal.h>
#include <spawn.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
extern char **environ;
int main(int argc, char **argv) {
  const char *path = argc > 1 ? argv[1] : "";
  posix_spawnattr_t a; sigset_t s; pid_t pid = -1; int st, err;
  char *args[] = { (char *)path, NULL };
  posix_spawnattr_init(&a);
  posix_spawnattr_setflags(&a, POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK);
  sigfillset(&s); posix_spawnattr_setsigdefault(&a, &s);
  sigemptyset(&s); posix_spawnattr_setsigmask(&a, &s);
  err = posix_spawn(&pid, path, NULL, &a, args, environ);
  posix_spawnattr_destroy(&a);
  if (pid > 0) waitpid(pid, &st, 0);
  printf("probe path=\"%s\" err=%d (%s) pid=%d status=%d\n", path, err, strerror(err), (int)pid, WIFEXITED(st) ? WEXITSTATUS(st) : -1);
  return 0;
}
