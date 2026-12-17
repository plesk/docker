#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <pthread.h>
#include <spawn.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static int (*original_spawn)(pid_t *, const char *, const posix_spawn_file_actions_t *,
                             const posix_spawnattr_t *, char *const[], char *const[]);
static int (*original_getsockopt)(int, int, int, void *, socklen_t *);
static pthread_once_t functions_once = PTHREAD_ONCE_INIT;

static void resolve_functions(void) {
    original_spawn = dlsym(RTLD_NEXT, "posix_spawn");
    original_getsockopt = dlsym(RTLD_NEXT, "getsockopt");
}

int posix_spawn(pid_t *pid, const char *path, const posix_spawn_file_actions_t *actions,
                const posix_spawnattr_t *attributes, char *const argv[], char *const envp[]) {
    static const char prefix[] = "/proc/self/fd/";
    pthread_once(&functions_once, resolve_functions);
    if (!original_spawn)
        return ENOSYS;

    /* Rosetta reopens the executable after the child's CLOEXEC descriptors close.
     * systemd's parent keeps its pinned executor open, so use the parent's path.
     * This is deliberately limited to numeric fd paths spawned by PID 1.
     */
    if (getpid() == 1 && strncmp(path, prefix, sizeof(prefix) - 1) == 0) {
        const char *fd = path + sizeof(prefix) - 1;
        if (*fd && strspn(fd, "0123456789") == strlen(fd)) {
            char parent_path[96];
            int length = snprintf(parent_path, sizeof(parent_path), "/proc/1/fd/%s", fd);
            if (length < 0 || (size_t)length >= sizeof(parent_path))
                return ENAMETOOLONG;
            return original_spawn(pid, parent_path, actions, attributes, argv, envp);
        }
    }
    return original_spawn(pid, path, actions, attributes, argv, envp);
}

int getsockopt(int fd, int level, int option, void *value, socklen_t *length) {
    pthread_once(&functions_once, resolve_functions);
    if (!original_getsockopt) {
        errno = ENOSYS;
        return -1;
    }
    socklen_t supplied = length ? *length : 0;
    int result = original_getsockopt(fd, level, option, value, length);

    /* QEMU can return ERANGE without increasing the required group-list size.
     * systemd retries that forever. Advertise this particular broken operation
     * as unsupported, a case sd-bus already handles. Preserve normal native
     * ERANGE resizing and all other socket options, errors, users and groups.
     */
    if (result < 0 && errno == ERANGE && getpid() == 1 &&
        level == SOL_SOCKET && option == SO_PEERGROUPS && length && *length <= supplied)
        errno = ENOPROTOOPT;
    return result;
}
