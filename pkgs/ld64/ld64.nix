# ld64 for build machines that are not Darwin: nixpkgs' ld64 (the same Apple
# release, patches and Meson build that Darwin hosts link with) plus what its
# sources take from Darwin's libc. Host tool only; default.nix uses nixpkgs'
# package unchanged on Darwin.
#
# The linker's behavior does not depend on the build machine, except:
#   * output is written with pwrite, as ld64 does on file systems other than
#     HFS and APFS, never through a mapping;
#   * with neither -platform_version nor an SDK, Darwin's ld64 takes the SDK
#     version from the running kernel. That lookup fails here (compat/sys/sysctl.h).
{ lib
, ld64
, clangStdenv
, libbsd
, libuuid
, swift-corelibs-libdispatch
, llvmSource
, sources
, linkFarm
}:

let
  # Mach-O and unwind format headers, from the projects that own them. The linker's C++
  # finds its own loader.h, fat.h and nlist.h (over LLVM's MachO.h) first;
  # loader.h here is for the C libcodedirectory.
  machoHeaders = linkFarm "ld64-mach-o-headers" (
    map
      (name: { name = "mach-o/${name}"; path = "${sources.cctools}/include/mach-o/${name}"; })
      [ "arm/reloc.h" "arm64/reloc.h" "loader.h" "ranlib.h" "reloc.h" "stab.h" "x86_64/reloc.h" ]
    ++ [
      { name = "mach-o/fixup-chains.h"; path = "${sources.dyld}/include/mach-o/fixup-chains.h"; }
    ]
    ++ map (name: { inherit name; path = "${llvmSource}/libunwind/include/${name}"; })
      [ "__libunwind_config.h" "libunwind.h" "mach-o/compact_unwind_encoding.h" ]
  );

  cflags = [
    "-fblocks"
    "-isystem ${lib.getDev libbsd}/include/bsd"
    "-DLIBBSD_OVERLAY"
    "-I${./compat}"
    "-I${../../lib/host-compat/host}"
    "-I${machoHeaders}"
    "-D_GNU_SOURCE"
    "-include ${./compat}/ld64-host.h"
  ];
in

(ld64.override { stdenv = clangStdenv; }).overrideAttrs (old: {
  pname = "minidarwin-ld64";
  outputs = [ "out" ];

  buildInputs = old.buildInputs ++ [ libbsd libuuid swift-corelibs-libdispatch ];

  env = (old.env or { }) // {
    NIX_CFLAGS_COMPILE = toString cflags;
    NIX_LDFLAGS = "-ldispatch -lBlocksRuntime -lbsd -luuid";
  };

  postPatch = (old.postPatch or "") + ''
        # On the include path, this header would replace libc's <endian.h>.
        mv src/ld/code-sign-blobs/endian.h src/ld/code-sign-blobs/blob_endian.h
        substituteInPlace src/ld/code-sign-blobs/blob.h \
          --replace-fail '"endian.h"' '"blob_endian.h"'

        # Linux's statfs has no file system name, and nothing is mapped; the
        # signal handler that removes a mapped output is then never installed.
        substituteInPlace src/ld/OutputFile.cpp \
          --replace-fail '#include <sys/mount.h>' '#include <sys/vfs.h>' \
          --replace-fail '(strcmp(fsInfo.f_fstypename, "hfs") == 0) || (strcmp(fsInfo.f_fstypename, "apfs") == 0)' 'false' \
          --replace-fail '::fcntl(sDescriptorOfPathToRemove, F_GETPATH, path) == 0' 'false'

        # A no-op in Darwin's ld64 too, but glibc declares it noexcept.
        substituteInPlace src/ld/ld.cpp \
          --replace-fail 'void * dso_handle);' 'void * dso_handle) noexcept;' \
          --replace-fail 'void * dso_handle)
    {' 'void * dso_handle) noexcept
    {' \
          --replace-fail 'extern "C" double log2 ( double );' '#include <math.h>'

        # Only the linker: the dump tools beside it have no user here.
        substituteInPlace src/meson.build --replace-fail "subdir('other')" ""

        # Mach-O linker options for ld itself.
        substituteInPlace src/ld/meson.build \
          --replace-fail "'-Wl,-exported_symbol,__mh_execute_header'," "" \
          --replace-fail "'-Wl,-stack_size,0x02000000'," "" \
          --replace-fail "'-Wl,-client_name,ld'," ""
  '';

  # nixpkgs' check relinks ld64 with itself, which needs a Darwin host.
  # The Mach-O outputs of this linker are checked by the packages using it.
  doInstallCheck = false;
  postInstall = "";

  meta = old.meta // { platforms = lib.platforms.linux; };
})
