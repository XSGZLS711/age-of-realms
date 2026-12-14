// Small development bundle launcher. Resolve everything relative to this bundle.
#include <mach-o/dyld.h>
#include <limits.h>
#include <stdio.h>
#include <unistd.h>
#include <libgen.h>
int main(void) {
    char exe[PATH_MAX];
    uint32_t len = sizeof(exe);
    if (_NSGetExecutablePath(exe, &len) || chdir(dirname(exe))) return 1;
    execl("../Helpers/Godot.app/Contents/MacOS/Godot","Godot","--path","../Resources/Game", (char*)0);
    perror("Godot");
    return 2;
}
