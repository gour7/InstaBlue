// Minimal C-function rebinding: points the imported-symbol slots of selected images at our
// replacement. Used for Security.framework (SecItem*), which has no Objective-C entry point.
#pragma once
#include <stdbool.h>
#include <mach-o/loader.h>

typedef struct {
    const char *name;     // C symbol name without the leading underscore, e.g. "SecItemAdd"
    void *replacement;
} IORebinding;

// Decides whether an image (by path) gets rebound.
typedef bool (*IORebindFilter)(const char *imagePath);

// Rebinds `rebindings` in every image accepted by `filter`, now and when new images load.
// Returns immediately; the count of patched slots is available afterwards.
void IORebindSymbols(const IORebinding *rebindings, int count, IORebindFilter filter);
unsigned IORebindPatchedSlots(void);
