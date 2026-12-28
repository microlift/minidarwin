# man, as man/Makefile installs it: a shell script, also reached as manpath,
# apropos and whatis (it looks at $0), its man.conf and man pages.
#
# It runs other tools by absolute path; pkgs/rootfs.nix checks that the tree
# has them. Hard links are relative symlinks here, as in mk-cmds.nix.
# Not reproduced: the OpenSourceVersions/OpenSourceLicenses files and tests.
{ lib, mkDarwinPackage, sources, toolchain }:

mkDarwinPackage {
  pname = "man";
  version = lib.removePrefix "man-" sources.man.rev;
  src = sources.man;
  inherit toolchain;
  dontBuild = true; # its Makefiles need Apple's CoreOS makefiles

  installPhase = ''
    runHook preInstall
    cd man
    install -Dm755 man.sh $out/usr/bin/man
    for l in manpath apropos whatis; do
      ln -s man $out/usr/bin/$l
    done
    install -Dm644 man.conf $out/private/etc/man.conf
    for m in apropos man manpath whatis; do
      install -Dm644 $m.1 $out/usr/share/man/man1/$m.1
    done
    install -Dm644 man.conf.5 $out/usr/share/man/man5/man.conf.5
    runHook postInstall
  '';

  meta.description = "man, manpath, apropos and whatis";
}
