/* Development bundle launcher. Resolve the local Godot runtime and pack from this app. */
#include <mach-o/dyld.h>
#include <limits.h>
#include <stdio.h>
#include <unistd.h>
#include <libgen.h>
int main(int argc, char *argv[]) {
    char exe[PATH_MAX];
    uint32_t len = sizeof(exe);
    if (_NSGetExecutablePath(exe, &len) || chdir(dirname(exe))) return 1;
    char *args[64]={"../Helpers/Godot.app/Contents/MacOS/Godot", "--main-pack", "../Resources/Realms.pck", NULL};
    for (int i=1; i<argc && i<61; ++i) args[2+i]=argv[i];
    execv(args[0],args);
    perror("Godot");
    return 2;
}
