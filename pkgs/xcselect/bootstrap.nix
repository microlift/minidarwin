# Host build of libxcselect and its tools for the tests (Makefile): system
# paths go under $XCSELECT_TEST_ROOT. Not for installing anything.
{ lib, stdenv, pkg-config, libxml2, zlib, openssl, hostCompat }:

hostCompat.programs.stdenv.mkDerivation {
  pname = "xcselect-test-build";
  version = "2418";
  src = ./.;
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ libxml2 zlib openssl ] ++ hostCompat.programs.buildInputs;
  # The Makefile's own values are Mach-O's.
  preBuild = lib.optionalString (!stdenv.hostPlatform.isDarwin) ''
    makeFlagsArray+=(
      SHLIB_FLAGS="-shared -fPIC -Wl,-soname,libxcselect.dylib"
      RPATH='$$ORIGIN/../lib'
    )
  '';
  env = lib.optionalAttrs (!stdenv.hostPlatform.isDarwin) {
    NIX_CFLAGS_COMPILE = toString hostCompat.programs.cflags;
    NIX_LDFLAGS = toString hostCompat.programs.libs;
  };

  installPhase = ''
    runHook preInstall
    install -Dm755 libxcselect.dylib $out/lib/libxcselect.dylib
    for tool in xcode-select xcrun tool-shim xtool-shim xcselect-install; do
      install -Dm755 $tool $out/bin/$tool
    done
    runHook postInstall
  '';

  meta.description = "Host build of libxcselect and its tools, for tests";
}
