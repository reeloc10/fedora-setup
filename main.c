// File: main.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stdio.h>

int main(void) {
    int x = 20;
    int y = 22;
    int z = x + y;
    printf("Hello from isolated sysroot Clang!\n");
    printf("z = %d\n", z);
    return 0;
}
