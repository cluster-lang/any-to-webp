// Pure Cluster upload pipeline: convert raw images with cwebp, archive raw
// originals, prepend URLs to the log, sync Git, and trigger Cloudflare.

import "std/sysutil.cl"
import "std/sys.cl"
import "src/paths.cl"
import "src/filename.cl"
import "src/files.cl"

fn up_shell_quote(s: string) -> string:
    out := "'"
    i := 0
    n := string_length(s)
    while i < n:
        b := byte_at(s, i)
        if b == 39:
            out = out + "'" + chr(92) + "''"
        else:
            out = out + substring(s, i, 1)
        i = i + 1
    return out + "'"

fn up_join_urls(&urls: vector[string]) -> string:
    out := ""
    i := 0
    n := list_size(urls)
    while i < n:
        if i > 0:
            out = out + "\n\n"
        out = out + urls[(i)]
        i = i + 1
    return out

fn up_update_url_log(log_file: string, &new_urls: vector[string]) -> int:
    if list_size(new_urls) == 0:
        return 0
    existing := ""
    if file_exists(log_file) == 1:
        existing = file_read(log_file)
    content := up_join_urls(new_urls) + "\n\n" + existing
    ok := file_write(log_file, content)
    if ok == 1:
        return 0
    return 1

fn up_warn_status(label: string, rc: int):
    if rc != 0:
        put "Warning: " + label + " failed (status " + to_text(rc) + ")"

fn up_trigger_deploy(base: string, count_txt: string, no_sync: int):
    deployer_path := up_path_join(up_dirname(base), up_repo_public_name())
    if fs_is_dir(deployer_path) == 1:
        put "Triggering Cloudflare via SSH push to deployer repo..."
        qd := up_shell_quote(deployer_path)
        deploy_msg := "Deploy assets: " + count_txt + " images"
        deploy_cmd := "git -C " + qd + " commit --allow-empty -m " + up_shell_quote(deploy_msg) + " && git -C " + qd + " push origin main"
        rc_dep := sys_run(deploy_cmd)
        up_warn_status("deployer trigger", rc_dep)
        return
    trigger_pat := sys_env_get("TRIGGER_PAT")
    if trigger_pat != "":
        put "Triggering Cloudflare via API..."
        url := "https://api.github.com/repos/" + up_github_username() + "/" + up_repo_public_name() + "/dispatches"
        payload := chr(123) + chr(34) + "event_type" + chr(34) + ":" + chr(34) + "deploy_assets" + chr(34) + chr(125)
        curl_cmd := "curl -sS -X POST -H " + up_shell_quote("Accept: application/vnd.github.v3+json") + " -H " + up_shell_quote("Authorization: token " + trigger_pat) + " " + up_shell_quote(url) + " -d " + up_shell_quote(payload)
        rc_curl := sys_run(curl_cmd)
        up_warn_status("GitHub dispatch", rc_curl)

fn up_process_images(base_in: string, no_sync: int) -> int:
    base := base_in
    if base == "":
        base = sys_cwd()
    if base == "":
        base = "."
    real := fs_realpath(base)
    if real != "":
        base = real

    raw_dir := up_path_join(base, "raw_images")
    processed_dir := up_path_join(base, "already_optimize_image")
    public_root := up_path_join(up_path_join(base, "Public"), "images")
    url_log_dir := up_path_join(base, "optimized_image_url")
    url_log_file := up_path_join(url_log_dir, "optimized_image_url.txt")

    fs_mkdir_p(public_root)
    fs_mkdir_p(url_log_dir)
    fs_mkdir_p(processed_dir)

    files := up_collect_images(raw_dir)
    if list_size(files) == 0:
        put "No new images found."
        return 0

    new_urls := vector[string]()
    failed := 0
    i := 0
    while i < list_size(files):
        file := files[(i)]
        base_name := up_basename(file)
        webp_name := up_webp_filename(file)
        out_path := up_path_join(public_root, webp_name)
        put "Processing: " + webp_name

        cmd := "cwebp -q 60 -m 6 -pass 10 -mt -resize 1280 0 " + up_shell_quote(file) + " -o " + up_shell_quote(out_path) + " >/dev/null 2>&1"
        rc := sys_run(cmd)
        if rc != 0:
            put "Warning: cwebp failed for " + base_name + " (status " + to_text(rc) + ")"
            failed = 1
        else:
            backup_path := up_path_join(processed_dir, base_name)
            mrc := sys_rename(file, backup_path)
            if mrc != 0:
                put "Warning: could not move " + base_name + " to processed dir (status " + to_text(mrc) + ")"
                failed = 1
            else:
                final_url := "https://assets.tmpnews.com/images/" + webp_name
                list_push(new_urls, final_url)
        i = i + 1

    if list_size(new_urls) > 0:
        lrc := up_update_url_log(url_log_file, new_urls)
        if lrc != 0:
            put "Warning: could not update URL log " + url_log_file
            failed = 1

    if no_sync == 0 and list_size(new_urls) > 0:
        put "Syncing to Private Storage..."
        qb := up_shell_quote(base)
        rc_add := sys_run("git -C " + qb + " add .")
        up_warn_status("git add", rc_add)
        count_txt := to_text(list_size(new_urls))
        commit_msg := "Upload: " + count_txt + " images"
        rc_commit := sys_run("git -C " + qb + " commit -m " + up_shell_quote(commit_msg))
        up_warn_status("git commit", rc_commit)
        rc_push := sys_run("git -C " + qb + " push origin main")
        up_warn_status("git push", rc_push)
        up_trigger_deploy(base, count_txt, no_sync)
    elif no_sync == 0:
        put "No images were converted; skipping sync and deploy."

    if list_size(new_urls) > 0:
        put "\nNEW URLS:"
        j := 0
        while j < list_size(new_urls):
            put new_urls[(j)]
            j = j + 1

    if failed != 0:
        return 1
    return 0
