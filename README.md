# VORTEXIA X INFINITY - build repository

This repository exists for one reason: to build the VORTEXIA browser on GitHub's free hosted
runners, because a Chromium build does not fit in one six-hour job and a build machine is not
available.

**It contains no readable source.** The VORTEXIA layer is `vortexia-src.tar.gz.enc`, one
AES-256-CBC file (PBKDF2, 200,000 iterations, SHA-256) around a gzip tar, with its SHA-256 next to
it. The passphrase is a repository secret, `VORTEXIA_SRC_KEY`. A run decrypts the layer inside the
runner, integrates it into the pinned Chromium checkout, and builds. The repository holds the
encrypted bundle, the pin, the decryption script, and the workflow that drives the build.

## Files

| Path | What it is |
|---|---|
| `chromium.pin` | the Chromium version to build |
| `vortexia-src.tar.gz.enc` | the encrypted VORTEXIA layer |
| `vortexia-src.tar.gz.sha256` | its hash, checked before decryption |
| `ci/unseal.sh` | verifies the hash, decrypts, extracts |
| `.github/workflows/vortexia-android.yml` | the build: one plan job and six relay stages |
| `docs/CI.md` | the full description, including the documented GitHub limits it is designed around |

Everything else the build needs (prepare, build, checkpoint, restore, sign, scrub, size report, GN
args) lives inside the encrypted bundle and is called from there, so there is one copy of each
script.

## Running it

Actions, then `vortexia-android`, then Run workflow. Defaults are ARM64, desktop-Android mode on
(extensions), 4 compile jobs, 280 minutes per stage, 3800 MB checkpoint budget.

Each stage compiles for its budget, saves the trimmed build tree to the Actions cache, and hands it
to the next stage. If a checkpoint comes out over budget the stage stops and reports the sizes
instead of switching to a smaller variant by itself. When the build finishes, the APK is the
artifact `vx-apk-<run id>`.

A cold ARM64 build is expected to take four to six stages and twelve to twenty-four hours of wall
clock. `docs/CI.md` says which numbers are measurements and which are still estimates.

## What this repository is not

It is not the product, and it is not a source release. The source archive, the documentation and
the decision record live with the project, not here. Nothing in this repository is published as a
downloadable browser.
