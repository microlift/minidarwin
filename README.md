# minidarwin

Pure, reproducible Nix bootstrap of a minimal Darwin userland from Apple's released sources, starting from bare Clang.

## Requirements

- Nix with flakes enabled
- A build host of `x86_64-linux`, `aarch64-darwin` or `x86_64-darwin` (targets cross-compile)
- macOS 26 SDK release (`xnu-12377` / `minOS = "26.0"`)

## Usage

```bash
# XNU/Darwin specific headers
nix build .#sdk
nix flake check                    # SDK, runtime, libSystem, dispatch, C++ and release checks

# Libraries
nix build .#libsyscall             # libsystem_kernel.dylib
nix build .#libcxx                 # libc++.a (on compiler-rt + libunwind + libc++abi)
nix build .#libdispatch            # Apple's core libdispatch.dylib
nix build .#libSystem              # umbrella libSystem.B.dylib (includes dispatch)
nix build .#libmachO               # dyld's Mach-O reader (stage 5)
nix build .#libdyld                # public dyld API library (stage 5)
nix build .#cross.x86_64.dyld       # self-contained x86_64 dynamic linker
nix build .#efiBootImage .#bootDiskTest # EFI disk and firmware/loader checks
nix run .#qemuEfi                  # boot the EFI loader with QEMU TCG
nix build .#kernel .#kernelBootImage # real x86_64 XNU and its EFI disk
nix run .#qemuKernel               # kernel startup development with QEMU TCG
nix run .#qemuBoot                 # full userland startup, into a shell (Ctrl-A X quits)
nix build .#libcxxDylib .#libcxxabiDylib
nix build .#sdkStage4              # sysroot where plain `-lc++` links (RTTI included)
nix build .#ncurses .#libedit     # libncurses.5.4.dylib, libedit.3.dylib (stage 6)
nix build .#terminfo               # /usr/share/terminfo (stage 6)
nix build .#shellCmds             # date, env, find, id, mktemp, test, xargs, ash, ... (stage 6)
nix build .#libutil .#fileCmds    # libutil.dylib; ls, cp, mv, rm, touch, readlink, ... (stage 6)
nix build .#libmd .#textCmds      # libmd.dylib; cat, grep, sed, sort, head, tail, md5, ... (stage 6)
nix build .#libresolv             # libresolv.9.dylib (BIND resolver, dns_*); what w and rsync link (stage 6)
nix build .#libsystemConfiguration # libsystem_configuration.dylib, configd's DNS/network-state client over XPC (stage 6)
nix build .#advCmds .#basicCmds    # ps, stty, tty, locale, ...; mesg, write (stage 6)
nix build .#top                   # Apple process monitor and man page (stage 6)
nix build .#lsof                  # /usr/sbin/lsof and lsof(8) (stage 6)
nix build .#systemCmds            # arch, machine, sync, sysctl, getconf, ... (stage 6)
nix build .#patchCmds .#miscCmds .#awk  # diff, cmp, patch; cal, tsort, units; awk (stage 6)
nix build .#cron .#crontabs          # cron, crontab; newsyslog, periodic and their /etc files (stage 6)
nix build .#libressl              # primary TLS libraries and /usr/bin/openssl (stage 6)
nix build .#curl                  # /usr/bin/curl, libcurl.4.dylib and static libcurl, linked to LibreSSL (stage 6)
nix build .#libiconv              # libiconv.2.dylib, libcharset, encoding modules and tables, iconv (stage 6)
nix build .#man                   # man, manpath, apropos, whatis and man.conf (stage 6)
nix build .#mandoc .#less .#docCmds # what man runs: mandoc; less/more; makewhatis (stage 6)
nix build .#bzip2                 # libbz2, bzip2, bunzip2 and bzcat (stage 6)
nix build .#zip                   # zip, unzip and related utilities (stage 6)
nix build .#icu .#libxml2         # ICU 76 Unicode data/libraries; libxml2 with ICU support (stage 6)
nix build .#quickjs               # qjs, qjsc and the static JavaScript embedding library (stage 6)
nix build .#libswiftCore .#checks.aarch64-darwin.swiftLinkTest  # Swift 6.3.3 runtime, /usr/lib/swift (stage 6)
nix build .#libswiftDarwin .#libswiftStringProcessing .#libswiftFoundation  # Darwin overlay, Regex, Foundation's Swift half
nix build .#openssl098            # OpenSSL 0.9.8 under /compat/OS X/10.7 (stage 6)
nix build .#cross.x86_64.libstdcxx  # GCC 4.2.1 libstdc++ under /compat/OS X/10.8 (x86_64 only)
nix build .#certPem               # /etc/ssl/cert.pem from security_certificates' roots (stage 6)
nix build .#bash .#zsh           # Apple shells at /bin/bash, /bin/sh and /bin/zsh
nix build .#perl                 # Apple's Perl 5.34.1 and its standard library
nix build .#ncursesTools          # clear, tput, tset/reset, infocmp, tic, toe (stage 6)
nix build .#su .#sudo            # su, sudo/sudoedit and visudo, with PAM configuration (stage 6)
nix build .#dscl .#dsclTest         # /usr/bin/dscl and dseditgroup over the local dslocal node
nix build .#xcselect .#xcselectTest # xcode-select, xcrun, libxcselect, tool shims, CLT installer (docs/xcselect.md)
nix build .#liblzma                # /usr/lib/liblzma.5.dylib (XZ Utils), for mdpkg's pbzx payloads and tar
nix build .#launchd .#launchdTest   # C++ init/supervisor and isolated host tests
nix build .#open .#openTest         # /usr/bin/open and its on-demand default daemon, opend
nix build .#rootfs                 # assembled tree at real paths (/usr/lib/system, etc.)
nix build .#rootfsRelease          # that tree as a release: tarball, manifest, spec, bundle
nix build .#minidarwinSdk          # headers + .tbd stubs for building against that tree elsewhere
nix build .#sdkRelease             # the SDK as a release, in the same format
```

Direct `nix-build` also works: `nix-build -A sdk`, `nix-build -A libSystem` (`default.nix` is usable outside flakes).

Format with `nix fmt` (uses `nixpkgs-fmt`). `default.nix` and `pkgs/sdk-headers.nix` are not fmt-clean by design - format new files individually.

### Development shell

```bash
nix develop                        # CC/CXX = hermetic toolchain, $MINIDARWIN_SYSROOT set
nix develop .#cross-x86_64         # same, targeting x86_64

# Inside the shell:
$CC -isysroot $MINIDARWIN_SYSROOT hello.c -lSystem -o hello
```

`CC`, `CXX`, `MINIDARWIN_SYSROOT`, `MINIDARWIN_ARCH`, `MINIDARWIN_TRIPLE` are exported.

### Cross compilation

Nothing target-side is ever executed during a build, so either arch builds from any supported host,
with one exception on macOS: the Swift runtime's compiler (the `nixpkgs-swift` input's `swift`) only has its own
arch's LLVM backend, so an x86_64 rootfs from an arm64 Mac runs the x86_64 compiler under
Rosetta, and an Intel Mac cannot build the arm64 rootfs. On Linux the one compiler builds both;
ARM Linux is not a supported host, because nixpkgs has no working Swift compiler for it.

```bash
nix build .#rootfs                 # native (host arch)
nix build .#cross.x86_64.rootfs
nix build .#cross.aarch64.rootfs
nix build .#cross.x86_64.sdkTest .#cross.x86_64.runtimesTest .#cross.x86_64.libsystemTest \
  .#cross.x86_64.libdispatchTest .#cross.x86_64.cxxLinkTest
```

`packages`/`checks` are the native target. `legacyPackages.<system>.cross.<arch>` is the full retargeted set.

### Verification

```bash
nix build .#libSystem --rebuild
nix build .#rootfs --rebuild
nix-build --check -A libsyscall   # after a full nix-build -A libsyscall
```

All files are reproducible, and can be verified 1:1 from the build workflow too.

### Installing packages

`mdpkg` installs flat `.pkg` files into a writable copy of the rootfs.
You can install software with it, like so:

```bash
nix run .#mdpkg -- inspect -pkg package.pkg
nix run .#mdpkg -- install -pkg package.pkg -target ./my-root
```

Packages with install scripts need `-script-runner`; the host build ships a
`sandbox-exec` one. See [pkgs/installer/README.md](pkgs/installer/README.md)
for what is supported, how installs are made transactional, and receipts.

QuickJS supplies `qjs`, `qjsc`, a static embedding library and headers for
future Distribution JavaScript support. The rootfs includes the package;
`mdpkg` still rejects Distribution JavaScript. See
[pkgs/quickjs/README.md](pkgs/quickjs/README.md) for build checks and embedding.

### Launchd

The rootfs includes an independent C++ launchd and launchctl for core process supervision.
See [supported job keys and lifecycle behavior](pkgs/launchd/README.md). The one
job the rootfs enables is `org.minidarwin.opend`, which launchd starts on demand
when a client connects to its socket.

### open

`/usr/bin/open` takes Apple's options and hands a request to whatever daemon
serves `/private/var/run/org.minidarwin.open.sock`, under the
[open protocol](docs/open-protocol.md). The default daemon, `/usr/libexec/opend`,
resolves items through mailcap-style handler tables and `.app` bundles' XML
`Info.plist` files as the calling user; an environment such as a compatibility
layer can disable it and serve the same socket instead. See
[pkgs/open](pkgs/open/README.md).

### CI

After the Linux verifier tests pass, GitHub Actions runs two parallel jobs on
separate x86_64 Linux VMs (`ubuntu-latest`), one for each target, through
`.#cross.aarch64.*` and `.#cross.x86_64.*`. Both run the build checks, package a
release, and rebuild the rootfs and release to check determinism.
Tagged releases wait for both targets before verification and publication.

Build stages are kept in a [Cachix](https://www.cachix.org) binary cache, named by
the repository variable `CACHIX_CACHE`. Pushes to `main` and tags add to it with
the secret `CACHIX_AUTH_TOKEN`; pull requests only read it. Releases are built from
this cache, so only CI should be able to write to it. Without the variable, CI
builds everything from source.

## Releases and verification

Tagged releases publish `rootfsRelease` for both architectures, with a GitHub
artifact attestation for every file. Every hash in a published spec can be
reproduced with `nix build .#rootfsRelease` on the tagged commit. Releases are
meant to be consumed as a verified base system. The formats, the trust chain and
the verification rules are in [`docs/rootfs-spec.md`](docs/rootfs-spec.md).

```bash
# Check a download. Standard-library Python only, no Nix needed:
python3 scripts/mdrootfs.py verify --spec X.spec.yaml --manifest X.manifest.yaml --artifact X.tar.gz
python3 scripts/mdrootfs.py verify --bundle X.bundle.zip --spec trusted.spec.yaml
# Diff a live tree (e.g. a prefix) against the manifest -- missing / modified / wrong-type / mode:
python3 scripts/mdrootfs.py verify --manifest X.manifest.yaml --tree prefix/root --allow-extra
# Or through the flake:
nix run .#mdrootfs -- verify --bundle X.bundle.zip
```

Each release also publishes the **SDK** for each architecture
(`minidarwin-sdk-<arch>-r<N>.*`). It contains the headers, and a `.tbd` stub
for every dylib in the rootfs, made from that dylib and checked against it.
With it, a compiler on any machine can build binaries for minidarwin without
the system itself. The SDK uses the same format and is verified the same way.
Its identity has `kind: "sdk"`, and `rootfs_tree` gives the tree digest of the
rootfs it describes (see
[`docs/rootfs-spec.md`](docs/rootfs-spec.md#sdk-releases)).

```bash
python3 scripts/mdrootfs.py verify --spec S.spec.yaml --manifest S.manifest.yaml \
  --artifact S.tar.gz --extract-to sdk/
clang -target arm64-apple-macos26.0 -isysroot sdk/ -fuse-ld=lld hello.c -o hello
```

To cut a release, bump `sequence` in [`lib/release.nix`](lib/release.nix) and
push a `v*` tag. The workflow refuses a sequence that does not exceed the last
release's.

## Updating sources

```bash
scripts/update-sources.sh --check          # what would change
scripts/update-sources.sh xnu Libc         # update specific projects
scripts/update-sources.sh                  # update all (review diff)
```

Keep the set on one OS release of XNU. In particular `libsyscall` must match the `xnu` it came from or syscall numbers will disagree with `sys/syscall.h`.

## License and Scope Notice

MiniDarwin's MIT license applies only to the project's original build expressions, scripts, C++ implementation, and documentation. It does not apply to third-party source code, headers, libraries, executables, or other software fetched, built, packaged, or distributed by those expressions and scripts. Those components retain their respective licenses and notices, which govern their use and redistribution. The MIT license for MiniDarwin's build files does not grant rights to those components.
