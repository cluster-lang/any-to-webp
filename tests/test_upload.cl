// Pure Cluster tests for TMPnews assets filename cleaning, image discovery,
// URL log formatting, and shell quoting.

import "std/sysutil.cl"
import "src/paths.cl"
import "src/filename.cl"
import "src/files.cl"
import "src/upload.cl"

fn check_eq(label: string, got: string, want: string) -> int:
    if got != want:
        put "FAIL " + label + ": got [" + got + "] want [" + want + "]"
        return 1
    return 0

fn check_int(label: string, got: int, want: int) -> int:
    if got != want:
        put "FAIL " + label + ": got " + to_text(got) + " want " + to_text(want)
        return 1
    return 0

fn main() -> int:
    fails := 0

    // Filename cleaning parity cases
    fails = fails + check_eq("clean spaces/apostrophes", up_clean_stem("Hello World's Image"), "hello-worlds-image")
    fails = fails + check_eq("clean curly apostrophe", up_clean_stem("Pakistan’s Economy"), "pakistans-economy")
    fails = fails + check_eq("clean punctuation", up_clean_stem("(Test) 100% & more?!"), "test-100-more")
    fails = fails + check_eq("clean underscores", up_clean_stem("__A___B__"), "a-b")
    fails = fails + check_eq("clean repeated hyphens", up_clean_stem("---A----B---"), "a-b")
    fails = fails + check_eq("clean dots", up_clean_stem("F-35.A.B"), "f-35.a.b")
    fails = fails + check_eq("clean empty", up_clean_stem("()%&?"), "")

    // WebP filename derivation from paths
    fails = fails + check_eq("webp name", up_webp_filename("raw_images/News Image (1)!.JPG"), "news-image-1.webp")
    fails = fails + check_eq("webp nested", up_webp_filename("raw_images/a/b/My_Photo.png"), "my-photo.webp")
    fails = fails + check_eq("webp jpeg", up_webp_filename("raw_images/photo.JPEG"), "photo.webp")

    // Extension filter mirrors glob pattern
    fails = fails + check_int("jpg", up_is_image_name("a.jpg"), 1)
    fails = fails + check_int("jpeg", up_is_image_name("a.jpeg"), 1)
    fails = fails + check_int("png", up_is_image_name("a.png"), 1)
    fails = fails + check_int("JPG", up_is_image_name("a.JPG"), 1)
    fails = fails + check_int("PNG", up_is_image_name("a.PNG"), 1)
    fails = fails + check_int("webp", up_is_image_name("a.webp"), 1)
    fails = fails + check_int("JPEG not matched", up_is_image_name("a.JPEG"), 0)
    fails = fails + check_int("gif not matched", up_is_image_name("a.gif"), 0)

    // Shell quote safety
    fails = fails + check_eq("shell quote simple", up_shell_quote("abc"), "'abc'")
    fails = fails + check_eq("shell quote apostrophe", up_shell_quote("a'b"), "'a'\\''b'")

    // URL joining
    urls := vector[string]()
    list_push(urls, "https://assets.tmpnews.com/images/a.webp")
    list_push(urls, "https://assets.tmpnews.com/images/b.webp")
    fails = fails + check_eq("join urls", up_join_urls(urls), "https://assets.tmpnews.com/images/a.webp\n\nhttps://assets.tmpnews.com/images/b.webp")

    // Recursive discovery fixture
    test_root := "/tmp/opencode/tmpnews_assets_unit_fixture"
    sys_run("rm -rf " + up_shell_quote(test_root))
    fs_mkdir_p(test_root + "/raw_images/nested")
    file_write(test_root + "/raw_images/b_photo.JPG", "x")
    file_write(test_root + "/raw_images/a_photo.png", "x")
    file_write(test_root + "/raw_images/ignore.gif", "x")
    file_write(test_root + "/raw_images/nested/c_photo.webp", "x")
    found := up_collect_images(test_root + "/raw_images")
    fails = fails + check_int("collect count", list_size(found), 3)
    if list_size(found) == 3:
        fails = fails + check_eq("collect sorted 0", up_basename(found[(0)]), "a_photo.png")
        fails = fails + check_eq("collect sorted 1", up_basename(found[(1)]), "b_photo.JPG")
        fails = fails + check_eq("collect sorted 2", up_basename(found[(2)]), "c_photo.webp")

    // URL log prepend preserves previous content
    log_path := test_root + "/log.txt"
    file_write(log_path, "https://old.example/image.webp\n\n")
    log_urls := vector[string]()
    list_push(log_urls, "https://new.example/image.webp")
    lrc := up_update_url_log(log_path, log_urls)
    fails = fails + check_int("log update rc", lrc, 0)
    got_log := file_read(log_path)
    want_log := "https://new.example/image.webp\n\nhttps://old.example/image.webp\n\n"
    fails = fails + check_eq("log prepend", got_log, want_log)

    sys_run("rm -rf " + up_shell_quote(test_root))

    if fails == 0:
        put "ALL TEST_UPLOAD TESTS PASSED"
        return 0
    put "TEST_UPLOAD FAILURES: " + to_text(fails)
    return 1
