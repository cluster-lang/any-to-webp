// Directory traversal, image extension filtering, sorting, and file moves.

import "std/strings.zk"
import "std/sys.cl"
import "src/paths.cl"

fn up_is_image_name(name: string) -> int:
    if str_ends_with(name, ".jpg") == 1:
        return 1
    if str_ends_with(name, ".jpeg") == 1:
        return 1
    if str_ends_with(name, ".png") == 1:
        return 1
    if str_ends_with(name, ".JPG") == 1:
        return 1
    if str_ends_with(name, ".PNG") == 1:
        return 1
    if str_ends_with(name, ".webp") == 1:
        return 1
    return 0

fn up_walk_images(dir: string, &out: vector[string]):
    if fs_is_dir(dir) == 0:
        return
    entries := fs_list_dir(dir)
    i := 0
    while i < list_size(entries):
        name := entries[(i)]
        full := dir + "/" + name
        if fs_is_dir(full) == 1:
            up_walk_images(full, out)
        elif up_is_image_name(name) == 1:
            list_push(out, full)
        i = i + 1

fn up_sort_strings(&v: vector[string]):
    n := list_size(v)
    i := 1
    while i < n:
        key := v[(i)]
        j := i - 1
        while j >= 0 and v[(j)] > key:
            v[(j + 1)] = v[(j)]
            j = j - 1
        v[(j + 1)] = key
        i = i + 1

fn up_collect_images(raw_dir: string) -> vector[string]:
    out := vector[string]()
    up_walk_images(raw_dir, out)
    up_sort_strings(out)
    return out

fn up_move_file(src: string, dst: string) -> int:
    return sys_rename(src, dst)
