# TMPnews Assets (Cluster port)

> **Status:** This project is under active development — new features will be continuously added over time, and it is **ready for testing and real-world use**.

This repository contains a 100% pure Cluster port of the original Node.js asset uploader (`mobile-upload.js`). The original script is kept intact.

## What the Cluster version does

For every image under `raw_images/` matching the original glob (`jpg`, `jpeg`, `png`, `JPG`, `PNG`, `webp`):

1. Cleans the filename with the exact same rules as `mobile-upload.js`.
2. Converts it to `Public/images/<name>.webp` with `cwebp -q 60 -m 6 -pass 10 -mt -resize 1280 0`.
3. Moves the raw file to `already_optimize_image/`.
4. Prepends `https://assets.tmpnews.com/images/<name>.webp` to `optimized_image_url/optimized_image_url.txt`.
5. Runs `git add .`, `git commit -m "Upload: N images"`, and `git push origin main`.
6. Triggers Cloudflare deployment by pushing an empty commit to the sibling `TMPnews-assets-deployer-02` repo, or by calling the GitHub `dispatches` API with `TRIGGER_PAT` when the sibling repo is absent.

## Layout

```text
cl.toml                       Cluster package/build manifest
README.md                     This file
.gitignore                    Ignores raw_images/, already_optimize_image/, etc.
raw_images/                   <-- Put your new photos here (jpg/jpeg/png/webp)
already_optimize_image/       Originals are moved here after conversion
Public/images/                Generated .webp files are saved here
optimized_image_url/
  optimized_image_url.txt     URL log (new URLs are prepended)
bin/cluster-any-to-web        Built Cluster binary
src/main.cl                   CLI entry point (--base, --no-sync, --help)
src/paths.cl                  Path/name helpers and repo constants
src/filename.cl               Exact filename sanitization rules
src/files.cl                  Recursive image discovery, extension filter, sort, move
src/upload.cl                 Conversion, URL log update, Git sync, Cloudflare trigger
tests/test_upload.cl          Unit/fixture tests
```

## How to use

1. Copy your photos into `raw_images/` (subfolders are supported).
2. Run from this project folder:

```bash
cl run src/main.cl
```

or use the already-built binary:

```bash
./bin/cluster-any-to-web
```

Converted images appear in `Public/images/`, originals move to `already_optimize_image/`, and URLs are prepended to `optimized_image_url/optimized_image_url.txt`.

If you only want local conversion without Git sync / Cloudflare deploy:

```bash
./bin/cluster-any-to-web --no-sync
```

## Build and test

```bash
cl check src/main.cl
cl run src/main.cl
cl build src/main.cl --clil -o bin/cluster-any-to-web
cl build src/main.cl --llvm -o bin/cluster-any-to-web-llvm
cl run tests/test_upload.cl
```

Options:

```text
--base <dir>   Project root containing raw_images/ and Public/ (default: cwd or TMPNEWS_BASE)
--no-sync      Skip git add/commit/push and Cloudflare deploy trigger
-h, --help     Show help
```

The default run is equivalent to the original `node mobile-upload.js` executed from the repository root.
`cwebp`, `git`, and `curl` (only for the GitHub API trigger path) are invoked as external tools, just as in the original script.
