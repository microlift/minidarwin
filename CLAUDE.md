# CLAUDE.md

This file provides guidance to AI agents when working with code in this repository.

## What this is

MiniDarwin is a pure, reproducible Nix bootstrap of a minimal Darwin userland, built from Apple's released sources
starting from a bare Clang. Its outputs are a rootfs, an SDK (headers and `.tbd` stubs) describing that rootfs, and an
x86_64 XNU boot image. Releases are consumed as a verified base system by other projects, Rosemary among them.

`README.md` lists the build targets. `docs/` holds the specifications: release formats (`rootfs-spec.md`), booting
(`boot.md`), the `open` protocol (`open-protocol.md`) and `xcode-select`/`xcrun` behavior (`xcselect.md`).

## Build and test

Builds need an `x86_64-linux`, `aarch64-darwin` or `x86_64-darwin` host with flakes enabled. Either target architecture
builds from any of them, except that an Intel Mac cannot build the arm64 rootfs (the Swift compiler lacks the backend).

```sh
nix build .#cron                          # one package, native target
nix build .#cross.x86_64.cron             # the same package, retargeted
nix build .#checks.x86_64-linux.dsclTest  # one check (or another host system)
nix flake check                           # every check, native target
nix build .#rootfs                        # the assembled tree and its whole-tree checks
nix build .#rootfs --rebuild              # determinism check, after a normal build
nixpkgs-fmt <new-file.nix>                # format new files individually
python3 scripts/test_mdrootfs.py          # release verifier tests; needs no Nix or macOS
```

* Flakes only see files git tracks: `git add` a new file before building, or use a `path:` flake reference.
* Off Darwin, what Apple's build tools and this project's host test builds take from Darwin's libc comes from
  `lib/host-compat.nix` and `lib/host-compat/`. A change to `lib/host-compat/host` rebuilds every target artifact.
* Say plainly when a change was not built, and on which host it was; do not present a parse check as verification.
* `default.nix` and `pkgs/sdk-headers.nix` are deliberately not `nixpkgs-fmt`-clean. Do not reformat them.
* CI builds only some of the flake's checks (see `.github/workflows/rootfs.yml`). The `installerTest`, `xcselectTest`,
  `dsclTest`, `launchdTest`, `openTest`, Swift and kernel/boot checks are not among them, so run the relevant ones
  yourself.

## Layout

* **`default.nix`** - the package scope, ordered by bootstrap stage. Everything is wired together here.
* **`flake.nix`** - exposes the scope as `packages`, `checks`, `apps`, dev shells and `legacyPackages.<system>.cross`.
* **`lib/`** - `sources.nix` (every pinned source), `toolchain.nix`, `mk-darwin-package.nix` (base derivation for target
  artifacts), `host-compat.nix` (Darwin libc names for host tools built elsewhere), `build-support.sh` (the `md_*`
  build and verification helpers) and `release.nix` (release sequence).
* **`pkgs/`** - one directory per project. `pkgs/cmds/mk-cmds.nix` builds Apple's `*_cmds`-style projects;
  `pkgs/rootfs.nix` assembles the tree and checks it. `installer` (`mdpkg`), `launchd`, `open`, `dscl` and `xcselect`
  are this project's own implementations.
* **`scripts/`** - source-list generators, the release verifier (`mdrootfs.py`) and the tests that checks run.

### Bootstrap stages

Each stage may only depend on earlier ones, through the toolchain it is given:

1. SDK headers (`toolchainStage1`, freestanding)
2. the kernel interface, `libsyscall`
3. LLVM runtimes (`toolchainStage2`, still freestanding)
4. libSystem, linked in two passes to break its dependency cycle (`toolchainStage3` can link `-lSystem`; `toolchainStage4`
   can also link `-lc++`)
5. dyld and its libraries
6. userland
7. the assembled rootfs

Use the earliest toolchain that suffices: `toolchainStage3` for C userland, `toolchainStage4` for anything with C++.

## Ground rules

* **Purity.** Nothing from the host SDK, Xcode or `/usr` may reach a target artifact. `md_verify_pure` enforces this for
  linked libraries; do not weaken it to make a build pass.
* **Never execute target artifacts during a build.** This is what makes cross builds work. Tools needed at build time are
  host builds, such as the `*Bootstrap` packages.
* **Reproducibility.** Outputs must be identical byte for byte. Sort file lists, and let no timestamps, build paths or
  unordered output through.
* **Open sources only.** Do not vendor closed Apple headers, binaries or decompiled code. Where a private interface is
  needed, write a clean-room compat header declaring only what is used.
* **Declare holes, never hide them.** An import that nothing in the tree defines goes in `allowUndefined` with the library
  that provides it on macOS. Do not ship anything linked with a blanket `-undefined dynamic_lookup` (libSystem's first
  pass uses it only to break the cycle; the second pass links strictly), or a stub that pretends to succeed.
* **Match the OS release.** Apple pins follow the macOS 26 / `xnu-12377` set. `libsyscall` must come from the same `xnu` as
  the headers. Comment any pin outside that set with the reason.

## Adding or updating a package

1. Pin the source in `lib/sources.nix`, with a comment if it is headers-only, legacy or not from Apple.
2. For Xcode projects, generate `<project>-sources.nix` through `scripts/update-sources.sh` and add the project there.
   Never edit a generated list by hand; use `notCompiled` or the equivalent in the package.
3. Write `pkgs/<project>/<project>.nix`, taking install paths, flags and definitions from the project's Release settings.
4. Wire it into `default.nix`, `flake.nix`, `pkgs/rootfs.nix` (if it ships) and the target list in `README.md`.
5. Record in the package's header comment what is not reproduced from Apple's build, and why.

`scripts/update-sources.sh --check` shows available updates. It picks the newest tag of each project, not a consistent
OS release, so review its result rather than accepting it wholesale.

## Coding conventions

* Semantic accuracy, simplicity and self-explanatory code are prioritized over everything else. Prefer rejection over
  approximation: fail with a diagnostic naming what is unsupported. If inaccurate behavior is unavoidable, mark it with
  a `FIXME (ACCURACY): ...` comment explaining the inaccuracy.
* No program-specific hacks.
* Keep patches to Apple's sources minimal, and state in the package what each one is for.
* Comments should be short, ASCII-only, and explain *why* a constraint exists, not narrate what the code does. Package
  header comments may be longer where they document deviations from Apple's build.
* Do not use magic numbers. Use the constants macOS would, and name your own.
* `scripts/mdrootfs.py` must stay standard-library only and run on Python 3.8+. `docs/rootfs-spec.md` defines the formats
  it implements, so change the two together.

## Testing conventions

* Test observable behavior, with fixtures built independently of the tool under test.
* Tests run against temporary roots and must never modify the host system.
* Keep tests focused on semantic accuracy. Do not write giant "mega tests".
* When a package gains an important export or file, have its build verify it (`md_verify_symbols`,
  `md_verify_reexports`, or the checks in `pkgs/rootfs.nix`).

## Commits and PRs

Use short, imperative, lowercase subjects, scoped when the change is to one component: ``package `cron` and `crontab` ``,
`mdpkg: interpret "SHA1" as valid sha1`. Keep commits narrowly focused, and use the body for what was built, what was left
out and why. PRs should explain the behavior change and list the verification commands that were run, on which host and
for which target. Keep them small enough for a human to reasonably review.

Do not bump `sequence` in `lib/release.nix`, tag or publish a release unless asked to. The sequence only ever goes up.

ALWAYS ensure that you abide by the MiniDarwin AI policy documented in `AI_TOOL_POLICY.md`.

NEVER list any agent, model, or tool (AI-powered or otherwise) in a "co-authored-by" annotation in a commit message.
Only human contributors can be authors and accept the associated accountability.
