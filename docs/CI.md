# Building VORTEXIA with no computer and no money

This document describes how VORTEXIA's Chromium engine gets built on GitHub's free runners. It is
written to be followed from a phone.

**Status, stated plainly.** The workflows and scripts in `ci/` and `.github/workflows/` are written
and their shell syntax is checked. **None of them has been executed.** No Chromium build has run
anywhere, in this workspace or on GitHub, and no VORTEXIA browser APK exists yet. The only thing that
has actually compiled here is the Java/UI layer, which produced a clearly labelled UI shell (see
`docs/STATUS.md`). Every size and duration below is an estimate until the first run replaces it with
a measurement; `ci/size-report.sh` exists to take those measurements, and it runs in every stage.

---

## 1. The limits, with the numbers

These are GitHub's own documented limits, read from the current docs, not remembered:

| Limit | Number | Where it comes from |
|---|---|---|
| Job execution time, GitHub-hosted runner | 6 hours, then the job is terminated and fails | Actions limits |
| Workflow run | 35 days, at most 50 re-runs | Actions limits |
| Concurrent jobs, Free plan | 20 | Actions limits |
| Artifact storage, Free plan | **500 MB**, shared with GitHub Packages, and support cannot raise it | Actions limits |
| Artifacts per job | 500 | upload-artifact reference |
| Artifact retention | 1 to 90 days | upload-artifact reference |
| Cache storage | **10 GB per repository**, a separate allowance, not shared with artifacts | Actions billing and limits |
| Who pays for storage | storage billing is scoped to private and internal repositories; standard runners in public repositories are free | Actions billing |

Two consequences decide the whole design:

1. **The build tree cannot travel as an artifact.** A Chromium `out/` tree is tens of gigabytes raw
   and several gigabytes even trimmed and compressed hard. That is between four and ten times the
   entire Free-plan artifact allowance, and artifacts cannot be raised.
2. **It can travel through the cache.** The cache has its own 10 GB per repository, separate from
   artifacts, and one trimmed checkpoint is expected to land around 3 to 4.5 GB. Two fit; the
   workflow keeps the newest and deletes the rest.

So: the checkpoint goes through `actions/cache`, and artifacts carry only the APK and the logs,
which together stay far inside 500 MB.

The artifact allowance is also why the repository must be **public**: on a private repository the
500 MB cap applies to the APK and logs too, and storage is billed. On a public repository, standard
runners are free and storage is not billed. The source stays encrypted either way.

## 2. Why the build is split into stages

A GitHub-hosted job is killed at six hours and everything on the runner is destroyed. A cold
Chromium Android build on four cores does not fit in six hours, and it certainly does not fit when
the checkout, the toolchain and the object files all have to be produced inside one job.

The technique comes from reading four public repositories that solved the same problem:

| Repository | What was taken from it |
|---|---|
| `AcideFluorhydrique/chromium` | The relay itself: fixed time budget per stage, save the build tree, restore it in the next stage. Also the disk strategy (delete preinstalled toolchains, check free space, move `TMPDIR` and the caches to the big volume) and the hand-written `.gclient` that makes `src` unmanaged. |
| `kkhdwn/browser` | The Android GN flags for a desktop-style Chrome on a phone (`is_desktop_android = true` with `target_os = "android"`), the stall watchdog, `ninja -n` to log how many steps remain, and uploading the log and used args on failure. |
| `lingyicute/repoPackage` | Checkpoint handoff by identity plus SHA-256, and time-boxing every step instead of trusting one job timeout. |
| `holtdroid/chromium-builds` | Confirmation that a plain public repository plus free hosted runners is a working way to publish Chromium builds without paying. |

What was **not** taken: their source trees, their patches, their signing keys, their package names.
Only the build mechanics.

## 3. What a stage carries, and the budget

`ci/checkpoint.sh` packs only what ninja needs to resume: `out/Default/obj`, `out/Default/gen`, the
ninja state files and `args.gn`. It excludes `apks/`, `lib.unstripped/`, object `.d` files and
archives, because the link step regenerates them.

| Thing | Expected size | Where it goes |
|---|---|---|
| checkout (`src` plus deps) | re-fetched every stage, 30 to 60 min | not carried |
| trimmed checkpoint, compressed | 3 to 4.5 GB estimate, budget input `checkpoint_mb` default 3800 | Actions cache, 10 GB per repo |
| final APK | 150 to 300 MB | artifact, 500 MB allowance |
| logs, `plan.txt`, `args.used.gn` | kilobytes | artifact |

If a checkpoint comes out over budget, the stage **fails loudly** with the size breakdown. It does
not upload a useless partial artifact and it does not pretend the next stage can continue.

What the budget does **not** do is remove features. The only things switched off are debug symbols,
ThinLTO, PGO and field-trial config, which change nothing a user sees. WebRTC, extensions, codecs
and the sync stack stay in.

## 4. If the checkpoint does not fit

**The rule this pipeline follows: it stops and reports, it does not switch variants on its own.**
When a checkpoint comes out over budget the stage fails, the checkpoint is still saved, and the log
and the step summary carry the numbers that decide the next move: the size of `obj`, `gen` and
`args.gn`, the compressed checkpoint size, and the remaining ninja steps from `plan.txt`. Changing
the target to a smaller variant is a decision for the person asking for the build, not for the
workflow.

If that decision has to be made, these are the options, each one real:

1. **Narrow the target, not the features.** `desktop_android=false` produces the phone-UI build and
   a visibly smaller tree (the desktop UI and the extension stack are what make it large). It is a
   different product, not a trimmed one: extensions go away with it. That is why it is a decision and
   not a fallback the workflow takes by itself.
2. **One long job instead of a relay.** `deadline_minutes=320` in a single stage with `fresh=true`.
   This is the option with the best chance of finishing a `desktop_android=false` ARM64 build in one
   session, and the worst failure mode: if it overruns, all of it is lost.
3. **Raise `checkpoint_mb`.** The cache allowance is 10 GB, so a 4.5 to 5 GB checkpoint still fits.
   Beyond that the relay genuinely cannot continue, and the stage says so.
4. **Split by module: this does not work, and it is worth saying why.** Chromium's build is one ninja
   graph and the APK is one link. Splitting the graph into stages does not shrink the state that has
   to survive between them, which is exactly the thing that does not fit.
5. **A machine, or a paid larger runner.** Out of scope by your instruction, and listed only so the
   document is complete.

## 5. The repository holds no VORTEXIA source

The public repository that runs these builds contains:

```
.github/workflows/vortexia-android.yml     dispatcher, six stages
.github/workflows/vortexia-stage.yml       one stage, reusable
.github/workflows/build-engine.yml         single entry point for the phone
ci/pin.sh  ci/prepare.sh  ci/build.sh  ci/sign.sh
ci/checkpoint.sh  ci/restore.sh  ci/unseal.sh  ci/diagnose.sh  ci/size-report.sh
ci/scrub.sh  ci/windows/*.ps1
ci/args-android.gn  ci/args-windows.gn
chromium.pin
vortexia-src.tar.gz.enc                    the VORTEXIA layer, encrypted
vortexia-src.tar.gz.sha256                 its hash
```

The VORTEXIA code is not in the repository in readable form. It is one AES-256-CBC file (PBKDF2,
200,000 iterations, SHA-256) around a gzip tar, and the passphrase lives in the repository's secrets
as `VORTEXIA_SRC_KEY`. The runner decrypts it after checkout, integrates it into the Chromium
checkout, and builds. `ci/unseal.sh` verifies the SHA-256 before decrypting and fails loudly on a
wrong key. gzip rather than zstd because the same bundle has to open on the Linux and the Windows
runner, and tar plus gzip is the one pair both images already have.

Producing the bundle, on any machine that has the source plus `tar` and `openssl`:

```bash
VORTEXIA_SRC_KEY='the passphrase' tools/seal_source.sh
# writes build/public/vortexia-src.tar.gz.enc and .sha256
```

The round trip was run here: the bundle came out at 183,248 bytes, opened to 205 files with the
right passphrase, and failed cleanly with a wrong one.

| Secret | Required | What it is |
|---|---|---|
| `VORTEXIA_SRC_KEY` | yes | the passphrase used by `seal_source.sh` |
| `VORTEXIA_KEYSTORE_B64` | no | base64 of a release keystore; without it the APK is debug-signed and named `-debug-signed` |
| `VORTEXIA_KEYSTORE_PASS` | no | keystore password |
| `VORTEXIA_KEY_ALIAS` | no | key alias inside the keystore |

Rotating the key: seal again with the new passphrase, commit the two files, update the secret.

**One leak to know about.** The cache holds the decrypted layer's compiled output. Anyone who can
run a workflow on the repository's default branch can read that cache, and a pull request from a fork
can restore base-branch caches. Two rules follow: this repository takes `workflow_dispatch` only (no
`pull_request` trigger), and nobody gets write access to it except you. The workflow declares
`permissions: contents: read, actions: write` and nothing else.

## 6. How one run proceeds

`vortexia-android.yml` runs a `plan` job that resolves the version, then up to six `s1..s6` stages.
Each stage:

1. deletes preinstalled toolchains a Chromium build never uses, and reports free space;
2. picks the largest writable volume (`/mnt` when the runner has a second disk, otherwise `/`) and
   puts the checkout, `TMPDIR` and the caches there;
3. creates an 8 GB swap file (16 GB of RAM is not enough for parallel link steps);
4. restores the newest matching cache entry and re-stamps every restored file to now, because tar
   keeps the old timestamps and a fresh checkout is newer than them, which would make ninja rebuild
   everything it just restored;
5. on a cold start, fetches Chromium at the pinned tag, runs `install-build-deps.sh --android`,
   decrypts and integrates the VORTEXIA layer, and writes `out/Default/args.gn`;
6. compiles for `deadline_minutes` (default 280) under two watchdogs: a hard stop at the deadline
   plus 25 minutes, and a stall detector that interrupts ninja if the log has not grown for 25
   minutes;
7. if the APK appeared, signs it and reports `finished=true`, which makes the remaining stages skip;
8. otherwise packs the trimmed checkpoint, saves it to the cache under a key for this run and stage,
   and deletes older checkpoints so the 10 GB allowance is not wasted;
9. always uploads `build.log`, `plan.txt`, `args.used.gn` and the size report, and on failure prints
   a diagnosis (disk, memory, missing tools, failed steps).

Stage 2 continues from stage 1, and so on. A build that needs five stages costs five jobs; one that
finishes in two costs two. Nothing is paid either way on a public repository.

## 7. Running it from the phone

1. Open the repository in the GitHub app, then **Actions**.
2. Choose **Build Engine**, then **Run workflow**.
3. `target`: `android-phone-free`. Leave `version` empty to use `chromium.pin`.
4. `desktop_android`: `true`. Extensions are part of the specification, so the first run is the full build.
5. Run, then close the app. The run takes hours; you do not need to watch it.

When it finishes, the APK is the artifact `vx-apk-<run_id>`, signed, with its SHA-256 in the log.
The log artifact is `vx-log-<run_id>-<stage>`.

If a stage is cancelled or fails, the next run continues from the newest checkpoint unless
`fresh=true`.

## 8. Expected time

| Work | Estimate |
|---|---|
| checkout, dependencies, GN (cold) | 60 to 90 min |
| compiling and linking `chrome_public_apk`, `desktop_android=false` | 8 to 14 h total across stages |
| compiling and linking, `desktop_android=true` | 12 to 18 h total across stages |
| stages needed | 3 to 6 |
| total wall clock | 12 to 24 h |

Those numbers come from the flags and from what the four reference repositories report, not from a
run here. `plan.txt` records how many ninja steps remained at each stage boundary, which is the
honest progress signal.

## 9. `is_desktop_android = true`, and what it costs

This is Chromium's own configuration for a desktop-style browser on Android, and it is the route to
extensions on a phone that does not involve anybody else's fork. At our pin (159.0.8154.113)
`extensions/buildflags/buildflags.gni` contains:

```gn
enable_extensions = !is_android && !is_ios && !is_castos && !is_fuchsia
enable_desktop_android_extensions = is_desktop_android
enable_extensions_core = enable_extensions || enable_desktop_android_extensions
```

So `enable_extensions` alone is off on Android by design, and `is_desktop_android = true` is what
turns the core extensions system on there. The same file's comment says the port is incomplete and
the flag is an implementation detail: supported by upstream, not guaranteed stable.

What it gives: the desktop browser UI (toolbar, tab strip behaviour, `chrome://extensions`), the
extension install flow and CRX handling. What it costs:

- **Build time and tree size.** The desktop UI pulls in views and the extension stack, which is the
  difference between roughly 8 to 14 hours and 12 to 18, and the difference between a checkpoint
  that fits comfortably and one near the budget.
- **Memory.** Those targets are the ones that push a link step past 16 GB; the 8 GB swap exists for
  them.
- **APK size.** Tens of megabytes larger than the phone-UI build.
- **Touch behaviour.** Designed for a pointer. Usable with a finger, not the phone Chrome layout.
- **Verification.** The flag exists and is wired at our pin, but this build has never been compiled
  with it. The first green run is the proof, not this paragraph.

## 10. Windows

The Windows relay is written and **has never been run**. It is second in line: Android ARM64 first,
phone and Shield, then this.

| Piece | What it does |
|---|---|
| `.github/workflows/vortexia-windows.yml` | dispatcher, eight stages `w1..w8`, chained on `finished` |
| `.github/workflows/vortexia-windows-stage.yml` | one stage on `windows-2022`, 355-minute job cap |
| `ci/windows/prepare.ps1` | pin, fetch, `gclient sync`, decrypt, integrate through Git Bash, `gn gen`, plan |
| `ci/windows/build.ps1` | `ninja chrome` with a deadline and a stall watchdog, then packages the executable, its DLLs, resources and locales into `VORTEXIA-WINDOWS-x64.zip` |
| `ci/windows/checkpoint.ps1` / `restore.ps1` | 7-Zip archive of the trimmed tree, budget-checked, restored with every file re-stamped |
| `ci/windows/unseal.ps1` | the same bundle, opened with the openssl and tar that ship with Git for Windows |

Why eight stages and why it is the hardest of the three: the Windows toolchain and sysroots are
downloaded during the build, the tree is larger than Android's, there is no swap file trick, and the
image has about 90 GB of disk, which is close to the whole checkout plus `out/`. The checkpoint
budget defaults to 8000 MB there, inside the 10 GB cache allowance, and the same stop-and-report rule
applies.

Two honest caveats. The PowerShell has not been executed anywhere, so the first run should be
treated as a first attempt; and `ci/args-windows.gn` uses `is_official_build=false` with no LTO for
the same reason as Android, which makes a larger but slower browser than an official build.

## 11. What has and has not been run

| Thing | State |
|---|---|
| `ci/*.sh` shell syntax | checked with `bash -n`, all clean |
| the workflow YAML | parsed with a YAML parser, structure checked |
| `tools/seal_source.sh` + `ci/unseal.sh` | **ran**: 183,248-byte bundle, 205 files restored, wrong passphrase rejected with a clear error |
| `ci/scrub.sh` | **ran**: a log containing the passphrase came back with `***SCRUBBED***` |
| `ci/windows/*.ps1`, `vortexia-windows*.yml` | written, never run; no PowerShell here to even syntax-check them |
| `tools/build_ui_shell.sh` | **ran**, produced a signed UI-shell APK (no engine) |
| `ci/checkpoint.sh` and `ci/restore.sh` | **ran** on a synthetic tree: `apks/` and `lib.unstripped/` were excluded, the hash was verified, the files came back, and every restored file was re-stamped to now. Compression was stood in with gzip because this workspace has no `zstd`; the tar, trim and re-stamp logic is what was exercised |
| checkpoint over-budget path | **ran**: exits 3 with the size breakdown and the pointer to section 4 |
| `ci/prepare.sh`, `ci/build.sh` | never run: they need a runner with a Chromium checkout |
| the workflows themselves | never dispatched |
| a Chromium build | never happened, here or on GitHub |
| checkpoint and tree sizes | estimates; `ci/size-report.sh` measures them on the first run |

The first dispatch will almost certainly need one round of fixes. `args.used.gn`, `plan.txt`,
`build.log` and the size report from the failing stage are what those fixes are made from. Send those
back and the next version is corrected against real output instead of guesses.
