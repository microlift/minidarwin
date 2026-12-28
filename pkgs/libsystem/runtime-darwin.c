/* SPDX-License-Identifier: MIT
 * os_variant_has_internal_content as libdarwin's variant.c answers it on
 * macOS: whether the internal content marker is installed, unless an override
 * file disables it. variant.c itself needs libxpc, for its other predicates.
 * Its kern.osvariant_status cache is not consulted: only PID 1 may fill it,
 * and MiniDarwin's launchd does not.
 */
#include <fcntl.h>
#include <stdbool.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <os/variant_private.h>

#define INTERNAL_CONTENT_PATH "/System/Library/CoreServices/AppleInternalVariant.plist"
#define VAR_FILE_LEGACY "/var/db/disableAppleInternal"
#define VAR_FILE_OVERRIDE "/var/db/os_variant_override"
#define OVERRIDE_SIZE_LIMIT 1024 /* variant.c's _read_file default */

/* An override file that is empty, unreadable or too large disables all. */
static bool content_disabled(void) {
    if (access(VAR_FILE_LEGACY, F_OK) != 0 && access(VAR_FILE_OVERRIDE, F_OK) != 0)
        return false;

    int fd = open(VAR_FILE_OVERRIDE, O_RDONLY);
    if (fd == -1) return true;
    char buf[OVERRIDE_SIZE_LIMIT + 1];
    struct stat sb;
    bool usable = fstat(fd, &sb) == 0 && sb.st_size > 0 && sb.st_size <= OVERRIDE_SIZE_LIMIT
        && read(fd, buf, (size_t)sb.st_size) == (ssize_t)sb.st_size;
    close(fd);
    if (!usable) return true;
    buf[sb.st_size] = '\0';

    char *token, *rest = buf;
    while ((token = strsep(&rest, ",\n")) != NULL)
        if (strcmp(token, "content") == 0) return true;
    return false;
}

bool os_variant_has_internal_content(const char *subsystem) {
    (void)subsystem;
    return !content_disabled() && access(INTERNAL_CONTENT_PATH, F_OK) == 0;
}
