// Filename sanitization matching mobile-upload.js:
//   name.replace(/['"’`()%&?]/g, '')
//       .replace(/[\s_]+/g, '-')
//       .replace(/[^a-zA-Z0-9\-\.]/g, '')
//       .replace(/-+/g, '-')
//       .replace(/^-+|-+$/g, '')
//       .toLowerCase()

import "std/strings.zk"
import "src/paths.cl"

fn up_is_ascii_ws(b: int) -> int:
    if b == 32 or b == 9 or b == 10 or b == 13 or b == 12 or b == 11:
        return 1
    return 0

// Returns the byte length of a UTF-8 whitespace character at index i, or 0.
fn up_utf8_space_len(s: string, i: int) -> int:
    n := string_length(s)
    b0 := byte_at(s, i)
    if b0 == 194 and i + 1 < n:
        if byte_at(s, i + 1) == 160:
            return 2
    if b0 == 225 and i + 2 < n:
        if byte_at(s, i + 1) == 154 and byte_at(s, i + 2) == 128:
            return 3
    if b0 == 226 and i + 2 < n:
        b1 := byte_at(s, i + 1)
        b2 := byte_at(s, i + 2)
        if b1 == 128 and b2 >= 128 and b2 <= 138:
            return 3
        if b1 == 128 and (b2 == 168 or b2 == 169 or b2 == 175):
            return 3
        if b1 == 129 and b2 == 159:
            return 3
    if b0 == 227 and i + 2 < n:
        if byte_at(s, i + 1) == 128 and byte_at(s, i + 2) == 128:
            return 3
    if b0 == 239 and i + 2 < n:
        if byte_at(s, i + 1) == 187 and byte_at(s, i + 2) == 191:
            return 3
    return 0

fn up_clean_stem(stem: string) -> string:
    n := string_length(stem)

    // Step 1: remove ['"’`()%&?]
    a := ""
    i := 0
    while i < n:
        b0 := byte_at(stem, i)
        if b0 == 39 or b0 == 34 or b0 == 96 or b0 == 40 or b0 == 41 or b0 == 37 or b0 == 38 or b0 == 63:
            i = i + 1
        elif b0 == 226 and i + 2 < n and byte_at(stem, i + 1) == 128 and byte_at(stem, i + 2) == 153:
            i = i + 3
        else:
            a = a + substring(stem, i, 1)
            i = i + 1

    // Step 2: replace [\s_]+ with '-'
    bstr := ""
    in_run := 0
    i = 0
    alen := string_length(a)
    while i < alen:
        ch2 := byte_at(a, i)
        if ch2 == 95 or up_is_ascii_ws(ch2) == 1:
            if in_run == 0:
                bstr = bstr + "-"
                in_run = 1
            i = i + 1
        else:
            wl := up_utf8_space_len(a, i)
            if wl > 0:
                if in_run == 0:
                    bstr = bstr + "-"
                    in_run = 1
                i = i + wl
            else:
                in_run = 0
                bstr = bstr + substring(a, i, 1)
                i = i + 1

    // Step 3: remove anything not [a-zA-Z0-9\-\.]
    c := ""
    i = 0
    blen := string_length(bstr)
    while i < blen:
        ch3 := byte_at(bstr, i)
        if (ch3 >= 97 and ch3 <= 122) or (ch3 >= 65 and ch3 <= 90) or (ch3 >= 48 and ch3 <= 57) or ch3 == 45 or ch3 == 46:
            c = c + chr(ch3)
        i = i + 1

    // Step 4: collapse -+ into a single '-'
    d := ""
    prev_dash := 0
    i = 0
    clen := string_length(c)
    while i < clen:
        ch4 := byte_at(c, i)
        if ch4 == 45:
            if prev_dash == 0:
                d = d + "-"
                prev_dash = 1
        else:
            d = d + chr(ch4)
            prev_dash = 0
        i = i + 1

    // Step 5: trim leading/trailing '-'
    lo := 0
    hi := string_length(d)
    while lo < hi and byte_at(d, lo) == 45:
        lo = lo + 1
    while hi > lo and byte_at(d, hi - 1) == 45:
        hi = hi - 1
    if hi <= lo:
        return ""
    trimmed := substring(d, lo, hi - lo)

    // Step 6: lowercase
    return str_to_lower(trimmed)

fn up_webp_filename(path: string) -> string:
    base := up_basename(path)
    ext := up_path_extname(base)
    stem := up_strip_extname(base, ext)
    return up_clean_stem(stem) + ".webp"
