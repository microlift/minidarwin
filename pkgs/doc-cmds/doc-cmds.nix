# Stage 6: doc_cmds.xcodeproj -- /usr/libexec/makewhatis (see
# ../cmds/mk-cmds.nix), its makewhatis.local wrapper, which apropos(1) and
# whatis(1) run for a manual tree with no whatis database, and intro(1).
#
# Not reproduced: makewhatis' entitlements.plist (an AMFI version restriction;
# an ad-hoc signature carries none) and the OpenSourceVersions/
# OpenSourceLicenses files.
{ mkCmds
, sources
, toolchain
, zlib
}:

mkCmds {
  pname = "doc_cmds";
  src = sources.doc_cmds;
  inherit toolchain;
  sourceLists = import ./doc-cmds-sources.nix;

  # The same header, by its path in the SDK.
  postPatch = ''
    substituteInPlace makewhatis/makewhatis.c \
      --replace-fail '<System/sys/codesign.h>' '<sys/codesign.h>'
  '';

  tools.makewhatis = {
    installDir = "/usr/libexec";
    libraries = [{ pkg = zlib; l = "z"; }];
    cflags = [ "-I${zlib}/usr/include" ];
    man = {
      "makewhatis/makewhatis.8" = "/usr/share/man/man8/makewhatis.8";
      "makewhatis/makewhatis.local.8" = "/usr/share/man/man8/makewhatis.local.8";
    };
  };

  # Project-level Release settings (doc_cmds.xcodeproj): no language standard.
  cflags = [ "-Os" ]; # GCC_OPTIMIZATION_LEVEL (Release default)
  defines = [ "__FBSDID=__RCSID" ];
  ldflags = [ "-Wl,-dead_strip" ]; # DEAD_CODE_STRIPPING

  extraInstall = ''
    install -Dm755 makewhatis/makewhatis.local.sh $out/usr/libexec/makewhatis.local
    install -Dm644 intro.1 $out/usr/share/man/man1/intro.1
  '';
}
