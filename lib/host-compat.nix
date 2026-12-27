# What Apple's build-time tools need when compiled by the build machine's own
# compiler. On Darwin that is only the projects' own flags; elsewhere it
# supplies what they take from Apple's libc headers and linker. Host world
# only: nothing here may reach a target artifact.
{ lib, stdenv, clangStdenv, libbsd, libkqueue, libblocksruntime, sources, linkFarm }:

let
  inherit (stdenv.hostPlatform) isDarwin;
  machoHeaders = linkFarm "host-mach-o-headers" (map
    (name: { name = "mach-o/${name}"; path = "${sources.cctools}/include/mach-o/${name}"; })
    [ "fat.h" "loader.h" ]);
  # Darwin's kqueue drops a watch when its descriptor is closed, and EV_ADD on
  # an existing one updates it. libkqueue keeps the first and fails the second:
  # have EV_ADD replace the watch, also when its descriptor has been reused.
  kqueue = libkqueue.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/common/kevent.c --replace-fail \
        '    kn = knote_lookup(filt, src->ident);
          if (kn == NULL) {' \
        '    kn = knote_lookup(filt, src->ident);
          if (kn != NULL && (src->flags & EV_ADD) && !(src->flags & (EV_DELETE | EV_DISABLE)) &&
              (src->filter == EVFILT_READ || src->filter == EVFILT_WRITE)) {
              (void) knote_delete(filt, kn);
              kn = NULL;
          }
          if (kn == NULL) {'
      substituteInPlace src/linux/platform.c \
        --replace-fail 'if (errno == EBADF) {' 'if (errno == EBADF || errno == ENOENT) {'
    '';
  });
in
{
  buildInputs = lib.optional (!isDarwin) libbsd;

  cflags = lib.optionals (!isDarwin) [
    # libbsd's overlay: BSD functions (fmtcheck) and <sys/cdefs.h> macros
    # under the standard header names.
    "-isystem"
    "${lib.getDev libbsd}/include/bsd"
    "-DLIBBSD_OVERLAY"
    "-I${./host-compat/host}"
    "-include"
    "${./host-compat/host}/minidarwin-host.h"
    # As on Darwin; plain char is unsigned on some Linux architectures.
    "-fsigned-char"
  ];

  libs = lib.optional (!isDarwin) "-lbsd";

  # For the host builds of this project's own programs (mdpkg, launchd, open,
  # xcselect), which run in tests. Apart from cflags, so that a change for a
  # test does not rebuild the tools every target artifact depends on.
  programs = {
    # The sources are written for Clang: Darwin's compiler, and the target's.
    stdenv = if isDarwin then stdenv else clangStdenv;
    buildInputs = lib.optionals (!isDarwin) [ libbsd kqueue libblocksruntime ];
    cflags = lib.optionals (!isDarwin) [
      "-isystem ${lib.getDev libbsd}/include/bsd"
      "-DLIBBSD_OVERLAY"
      "-isystem ${./host-compat/host-programs}"
      "-isystem ${./host-compat/host}"
      "-isystem ${lib.getDev kqueue}/include/kqueue"
      "-isystem ${machoHeaders}"
      "-include minidarwin-host-program.h"
      "-fsigned-char"
      # -std=c11 hides what is not ISO C from glibc's headers.
      "-D_GNU_SOURCE"
    ];
    libs = lib.optionals (!isDarwin) [ "-lbsd" "-lkqueue" "-lBlocksRuntime" ];
  };

  # LibreSSL's sources without its configure script: which <endian.h> to use.
  # Darwin's is libkern/OSByteOrder.h, chosen by __APPLE__.
  libresslFlags = lib.optionalString (!isDarwin) "-DHAVE_ENDIAN_H";

  # ld64's -dead_strip; ELF linkers discard only whole sections.
  deadStripFlags =
    if isDarwin then [ "-Wl,-dead_strip" ]
    else [ "-ffunction-sections" "-fdata-sections" "-Wl,--gc-sections" ];
}
