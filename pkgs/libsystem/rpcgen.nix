# Apple's rpcgen for build machines other than Darwin, from the source
# nixpkgs' Darwin-only developer_cmds pins. Build-time only.
{ lib, stdenv, darwin, hostCompat, sources }:

stdenv.mkDerivation {
  pname = "rpcgen";
  inherit (darwin.developer_cmds) version src;
  inherit (hostCompat) buildInputs;
  postPatch = ''
    substituteInPlace rpcgen/rpc_main.c \
      --replace-fail '/usr/bin/cpp' '${lib.getBin stdenv.cc}/bin/cpp'
  '';
  buildPhase = ''
    runHook preBuild
    # Libinfo's <rpc/types.h>, the one Darwin's own rpcgen is built with.
    install -Dm644 ${sources.Libinfo}/rpc.subproj/types.h include/rpc/types.h
    # Darwin's <stdlib.h> includes <sys/wait.h>.
    $CC -O2 -std=gnu17 -w -Iinclude -include sys/wait.h ${lib.escapeShellArgs hostCompat.cflags} \
      -o rpcgen.bin rpcgen/*.c ${toString hostCompat.libs}
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    install -Dm755 rpcgen.bin $out/bin/rpcgen
    runHook postInstall
  '';
  meta = {
    description = "Sun RPC protocol compiler (build-time only)";
    license = lib.licenses.bsd3;
    platforms = lib.platforms.unix;
  };
}
