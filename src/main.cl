// Entry point for the pure Cluster TMPnews assets uploader.

import "std/sysutil.cl"
import "src/upload.cl"

fn up_print_usage():
    put "cluster-any-to-web (Cluster) - optimize images, log URLs, sync and deploy"
    put ""
    put "USAGE:"
    put "  cluster-any-to-web [OPTIONS]"
    put ""
    put "OPTIONS:"
    put "  --base <dir>   Project root containing raw_images/ and Public/ (default: cwd or TMPNEWS_BASE)"
    put "  --no-sync      Skip git add/commit/push and Cloudflare deploy trigger"
    put "  -h, --help     Show this help message"

fn main() -> int:
    if sys_arg_has("-h") == 1 or sys_arg_has("--help") == 1:
        up_print_usage()
        return 0
    base := sys_arg_get("--base", "")
    if base == "":
        base = sys_env_get("TMPNEWS_BASE")
    if base == "":
        base = sys_cwd()
    no_sync := 0
    if sys_arg_has("--no-sync") == 1:
        no_sync = 1
    return up_process_images(base, no_sync)
