#pragma once

#include <stdlib.h>
#include <string.h>

static inline char *bc_copy_string(const char *source)
{
    const size_t length = strlen(source) + 1;
    char *copy = malloc(length);
    if (copy) {
        memcpy(copy, source, length);
    }
    return copy;
}
