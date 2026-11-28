# Releasing the Web build

The Web export is not committed. A release is a `web-<sha>` GitHub Release
holding the exported files and a SHA-256 manifest; publishing it triggers
`.github/workflows/pages.yml`, which verifies the hashes and deploys to Pages.

## One command

```powershell
./tools/release_web.ps1 -Node "C:\path\to\node.exe"     # Node 22 or newer
```

It refuses a dirty tree, then runs every step below and stops at the first
failure. Use `-NoPublish` to build and verify without releasing.

## What it does (manual equivalent)

1. **Export** - `godot --headless --path . --export-release "Web" docs/index.html`
   (needs `builds/web-runtime/pecking-order.web.template_release.zip`, built by
   `tools/build_web_runtime.ps1`).
2. **Serve** - from `web/`: `node scripts/sync-game.mjs`, `vinext build`, then
   `PORT=3001 node scripts/start-production.mjs`.
3. **Capture opening shaders** - from `web/`, once per quality:
   `node tests/startup-phases-audit.mjs <dir>`, with
   `STARTUP_PREFERENCES=tools/web-runtime/capture-preferences-{high,low}.json`
   for high and low.
4. **Opening manifest** - `node tools/prepare_web_startup.mjs docs <3 audit.json>`.
5. **Capture gameplay shaders** - from `web/`:
   `node tests/flow-polish-performance-audit.mjs ../output/flow-before-runtime <dir> --profile-shaders --runs=after [--preferences=...]`.
6. **Final manifest** - step 4 plus `--gameplay=<dir>/0-after-shaders.json` for
   each quality. Expect roughly 60 programs per quality including a handful of
   gameplay programs.
7. **Verify** - rebuild the wrapper; `node --test web/tests/startup-shaders.test.mjs web/tests/frame-state.test.mjs`;
   from `web/`, `node tests/startup-shaders-browser-audit.mjs` (real pixels and
   fallbacks); `tools/verify_beta_release.ps1 -SkipGodot`.
8. **Publish** - push first; `tools/publish_web_build.ps1` creates the release; Pages
   deploys it. Check the live `index.startup-shaders.json.gz` matches.

## Fresh clone or CI

`tools/fetch_web_build.ps1` downloads the newest `web-*` release into `docs/`
(hash-checked). CI's Web job does this before its checks.

## Rolling back

Run the Pages workflow by hand with an older tag:
`gh workflow run pages.yml --ref master -f tag=web-<older-sha>`.
