#import "IORebind.h"
#import <Foundation/Foundation.h>
#include <dlfcn.h>
#include <string.h>
#include <stdlib.h>
#include <mach/mach.h>
#include <mach-o/dyld.h>
#include <mach-o/nlist.h>

static IORebinding *sRebindings;
static int sCount;
static IORebindFilter sFilter;
static unsigned sPatched;

unsigned IORebindPatchedSlots(void) { return sPatched; }

// Writes one pointer, making the page writable first when it lives in a read-only segment.
static void IOWritePointer(void **slot, void *value) {
    if (*slot == value) return;
    vm_address_t page = (vm_address_t)slot & ~(vm_address_t)(vm_page_size - 1);
    vm_size_t size = vm_page_size;
    kern_return_t kr = vm_protect(mach_task_self(), page, size, false, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (kr != KERN_SUCCESS) return;
    *slot = value;
    sPatched++;
}

static void IORebindSection(const struct section_64 *sect, intptr_t slide, const struct nlist_64 *symtab,
                            const char *strtab, uint32_t nsyms, const uint32_t *indirect, uint32_t nindirect) {
    uint32_t first = sect->reserved1;
    size_t slots = sect->size / sizeof(void *);
    void **pointers = (void **)((uintptr_t)slide + sect->addr);
    for (size_t i = 0; i < slots; i++) {
        if (first + i >= nindirect) break;
        uint32_t index = indirect[first + i];
        if (index & (INDIRECT_SYMBOL_ABS | INDIRECT_SYMBOL_LOCAL)) continue;
        if (index >= nsyms) continue;
        const char *name = strtab + symtab[index].n_un.n_strx;
        if (name[0] != '_') continue;
        for (int r = 0; r < sCount; r++) {
            if (strcmp(name + 1, sRebindings[r].name) == 0) {
                IOWritePointer(&pointers[i], sRebindings[r].replacement);
                break;
            }
        }
    }
}

static void IORebindImage(const struct mach_header *header, intptr_t slide) {
    if (header->magic != MH_MAGIC_64) return;
    Dl_info info;
    if (!dladdr(header, &info) || !info.dli_fname || !sFilter(info.dli_fname)) return;

    const struct segment_command_64 *linkedit = NULL;
    const struct symtab_command *symtabCmd = NULL;
    const struct dysymtab_command *dysymtabCmd = NULL;
    uintptr_t cursor = (uintptr_t)header + sizeof(struct mach_header_64);
    for (uint32_t i = 0; i < header->ncmds; i++) {
        const struct load_command *lc = (const struct load_command *)cursor;
        if (lc->cmd == LC_SEGMENT_64 && strcmp(((const struct segment_command_64 *)lc)->segname, SEG_LINKEDIT) == 0)
            linkedit = (const struct segment_command_64 *)lc;
        else if (lc->cmd == LC_SYMTAB) symtabCmd = (const struct symtab_command *)lc;
        else if (lc->cmd == LC_DYSYMTAB) dysymtabCmd = (const struct dysymtab_command *)lc;
        cursor += lc->cmdsize;
    }
    if (!linkedit || !symtabCmd || !dysymtabCmd || !dysymtabCmd->nindirectsyms) return;

    uintptr_t base = (uintptr_t)slide + linkedit->vmaddr - linkedit->fileoff;
    const struct nlist_64 *symtab = (const struct nlist_64 *)(base + symtabCmd->symoff);
    const char *strtab = (const char *)(base + symtabCmd->stroff);
    const uint32_t *indirect = (const uint32_t *)(base + dysymtabCmd->indirectsymoff);

    cursor = (uintptr_t)header + sizeof(struct mach_header_64);
    for (uint32_t i = 0; i < header->ncmds; i++) {
        const struct load_command *lc = (const struct load_command *)cursor;
        cursor += lc->cmdsize;
        if (lc->cmd != LC_SEGMENT_64) continue;
        const struct segment_command_64 *seg = (const struct segment_command_64 *)lc;
        if (strcmp(seg->segname, SEG_DATA) != 0 && strcmp(seg->segname, "__DATA_CONST") != 0 &&
            strcmp(seg->segname, "__AUTH_CONST") != 0 && strcmp(seg->segname, "__AUTH") != 0) continue;
        const struct section_64 *sect = (const struct section_64 *)(seg + 1);
        for (uint32_t s = 0; s < seg->nsects; s++, sect++) {
            uint32_t type = sect->flags & SECTION_TYPE;
            if (type == S_LAZY_SYMBOL_POINTERS || type == S_NON_LAZY_SYMBOL_POINTERS)
                IORebindSection(sect, slide, symtab, strtab, symtabCmd->nsyms, indirect, dysymtabCmd->nindirectsyms);
        }
    }
}

void IORebindSymbols(const IORebinding *rebindings, int count, IORebindFilter filter) {
    if (sRebindings || count <= 0 || !filter) return;   // one set per process
    sRebindings = malloc(sizeof(IORebinding) * count);
    memcpy(sRebindings, rebindings, sizeof(IORebinding) * count);
    sCount = count;
    sFilter = filter;
    // Called for every image already loaded, then for each new one.
    _dyld_register_func_for_add_image(IORebindImage);
}
