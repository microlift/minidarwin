# The same sources built in the host world, to install packages into a rootfs
# from the build machine (MiniDarwin has no dyld yet, so its own mdpkg cannot
# run). On macOS, adds the sandbox-exec script runner.
{ lib, stdenv, pkg-config, libxml2, zlib, openssl, xz, python3, bash, coreutils, gnused, gnugrep, findutils, quickjsBuildRoot, appleRootCA, hostCompat }:

hostCompat.programs.stdenv.mkDerivation {
  pname = "mdpkg-bootstrap";
  version = "1.0.0";
  src = ./.;
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ libxml2 zlib openssl xz ] ++ hostCompat.programs.buildInputs;
  env = lib.optionalAttrs (!stdenv.hostPlatform.isDarwin) {
    NIX_CFLAGS_COMPILE = toString hostCompat.programs.cflags;
    NIX_LDFLAGS = toString hostCompat.programs.libs;
  };
  makeFlags = [ "QUICKJS=${quickjsBuildRoot}" "APPLE_ROOT_CA=${appleRootCA}" ];

  installPhase = ''
    runHook preInstall
    install -Dm755 mdpkg $out/bin/mdpkg
    ${lib.optionalString stdenv.hostPlatform.isDarwin ''
    install -Dm755 sandbox-runner.py $out/libexec/mdpkg-sandbox-runner
    substituteInPlace $out/libexec/mdpkg-sandbox-runner \
      --replace-fail '@python@' '${python3}/bin/python3' \
      --replace-fail '@shell@' '${bash}/bin/bash' \
      --replace-fail '@tools@' '${lib.makeBinPath [ coreutils gnused gnugrep findutils ]}'
    ''}
    install -Dm644 README.md $out/share/doc/mdpkg/README.md
    install -Dm644 ${quickjsBuildRoot}/share/licenses/quickjs/LICENSE $out/share/licenses/mdpkg/QuickJS-LICENSE
    runHook postInstall
  '';

  meta.description = "Host build of mdpkg, with a sandbox-exec script runner";
}
