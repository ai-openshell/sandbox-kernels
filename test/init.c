// SPDX-License-Identifier: Apache-2.0
#include <stdio.h>
#include <sys/reboot.h>
#include <unistd.h>

int main(void)
{
    puts("init reached");
    sync();
    reboot(RB_AUTOBOOT);
    return 1;
}
