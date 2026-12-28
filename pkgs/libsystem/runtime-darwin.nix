# One function of libsystem_darwin, which libcharset and rsync import:
# os_variant_has_internal_content (see runtime-darwin.c). The rest of
# libdarwin needs xpc and bootstrap, and stays absent; rootfs.nix still
# requires its imports to be declared.
{ mkDarwinPackage, sources, toolchain, libsystemTree2 }:
mkDarwinPackage {
  pname = "minidarwin-runtime-darwin";
  version = "1";
  inherit toolchain;
  dontUnpack = true;
  buildPhase = ''
    runHook preBuild
    export MD_SRCROOT=$PWD
    mkdir -p o
    install -Dm644 ${sources.Libc}/os/variant_private.h md-include/os/variant_private.h
    md_compile o "$CC" -Os -std=gnu11 -isystem md-include -- ${./runtime-darwin.c}
    md_dylib libsystem_darwin.dylib /usr/lib/system/libsystem_darwin.dylib o \
      -Wl,-umbrella,System -L${libsystemTree2}/usr/lib/system \
      -lsystem_kernel -lsystem_platform -lsystem_c
    runHook postBuild
  '';
  installPhase = ''
    install -Dm755 libsystem_darwin.dylib $out/usr/lib/system/libsystem_darwin.dylib
    md_verify_pure $out/usr/lib/system/libsystem_darwin.dylib
    md_verify_signed $out/usr/lib/system/libsystem_darwin.dylib
    md_verify_symbols $out/usr/lib/system/libsystem_darwin.dylib \
      _os_variant_has_internal_content
  '';
}
