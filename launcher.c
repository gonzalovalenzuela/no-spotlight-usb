// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

// ES: Ejecuta el script del bundle como proceso hijo, para que macOS atribuya
//     el permiso de volúmenes extraíbles a esta app y no a /bin/zsh.
// EN: Runs the bundled script as a child process, so macOS attributes the
//     removable volumes permission to this app and not to /bin/zsh.
#include <limits.h>
#include <mach-o/dyld.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>

extern char **environ;

int main(void) {
    char raw[PATH_MAX], path[PATH_MAX], script[PATH_MAX];
    uint32_t size = sizeof raw;
    if (_NSGetExecutablePath(raw, &size) != 0 || !realpath(raw, path)) return 1;

    // ES: Contents/MacOS/<ejecutable> -> Contents/Resources/<script>
    // EN: Contents/MacOS/<executable> -> Contents/Resources/<script>
    for (int i = 0; i < 2; i++) {
        char *slash = strrchr(path, '/');
        if (!slash) return 1;
        *slash = '\0';
    }
    int n = snprintf(script, sizeof script, "%s/Resources/no-spotlight-usb", path);
    if (n < 0 || (size_t)n >= sizeof script) return 1;

    char *args[] = {"/bin/zsh", "-f", script, NULL};
    pid_t pid;
    int error = posix_spawn(&pid, args[0], NULL, NULL, args, environ);
    if (error) {
        fprintf(stderr, "posix_spawn: %s\n", strerror(error));
        return 1;
    }
    int status;
    if (waitpid(pid, &status, 0) < 0) return 1;
    return WIFEXITED(status) ? WEXITSTATUS(status) : 1;
}
