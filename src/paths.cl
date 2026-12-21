// Path helpers for the TMPnews assets pipeline.

import "std/sysutil.cl"

fn up_github_username() -> string:
    return "TMPnews-assets"

fn up_repo_public_name() -> string:
    return "TMPnews-assets-deployer-02"

fn up_repo_private_name() -> string:
    return "TMPnews-assets-02"

fn up_path_join(a: string, b: string) -> string:
    return sys_path_join(a, b)

// POSIX-style basename matching Node path.basename on Linux.
fn up_basename(path: string) -> string:
    n := string_length(path)
    if n == 0:
        return ""
    end := n
    while end > 1 and byte_at(path, end - 1) == 47:
        end = end - 1
    i := end - 1
    while i >= 0:
        if byte_at(path, i) == 47:
            return substring(path, i + 1, end - i - 1)
        i = i - 1
    return substring(path, 0, end)

fn up_dirname(path: string) -> string:
    n := string_length(path)
    if n == 0:
        return "."
    end := n
    while end > 1 and byte_at(path, end - 1) == 47:
        end = end - 1
    i := end - 1
    while i >= 0:
        if byte_at(path, i) == 47:
            if i == 0:
                return "/"
            return substring(path, 0, i)
        i = i - 1
    return "."

// Node-style path.extname: dotfile names without another dot have no extension.
fn up_path_extname(path: string) -> string:
    base := up_basename(path)
    blen := string_length(base)
    if blen == 0:
        return ""
    i := blen - 1
    while i > 0:
        if byte_at(base, i) == 46:
            return substring(base, i, blen - i)
        i = i - 1
    return ""

fn up_strip_extname(base: string, ext: string) -> string:
    if ext == "":
        return base
    elen := string_length(ext)
    blen := string_length(base)
    if elen > blen:
        return base
    return substring(base, 0, blen - elen)
