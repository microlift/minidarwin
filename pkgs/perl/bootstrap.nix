# Host build of the two programs of perl's own build that it runs: miniperl
# and generate_uudmap, from the sources perl.nix builds for the target.
{ lib, stdenv, sources, ed }:

stdenv.mkDerivation {
  pname = "perl-bootstrap";
  version = "5.34.1-apple-${lib.removePrefix "perl-" sources.perl.rev}";
  src = sources.perl;
  nativeBuildInputs = [ ed ];

  configurePhase = ''
    runHook preConfigure
    source ${./prepare.sh}
    md_prepare_perl
    cd prepared/perl
    # hints/darwin.sh is for Apple's own build of the target, not this one.
    : > hints/darwin.sh
    # No nm: macOS has no libSystem file to scan, only the dyld shared cache,
    # and Configure would ask for one forever. The default firstmakefile,
    # "makefile", is Makefile itself where file names ignore case.
    # The C flags are the target's (config.sh); OPEN_SOURCE leaves out Apple's
    # private rootless.h.
    sh Configure -des -Dcc=cc -Dprefix=$out -Uusedl -Uusenm -Dfirstmakefile=GNUmakefile \
      -Dlocincpth=' ' -Dloclibpth=' ' ${if stdenv.hostPlatform.isDarwin then ''
        -Dccflags='-fno-common -DPERL_DARWIN -DOPEN_SOURCE -DPERL_USE_SAFE_PUTENV' \
      '' else ''
        -Dlibpth=${lib.getLib stdenv.cc.libc}/lib -Dusrinc=${lib.getDev stdenv.cc.libc}/include \
        -Dccflags=-D__private_extern__=extern \
      ''}
    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild
    make -j''${NIX_BUILD_CORES:-1} miniperl generate_uudmap
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin miniperl generate_uudmap
    runHook postInstall
  '';

  meta = {
    description = "Host miniperl and generate_uudmap for building MiniDarwin's perl";
    platforms = lib.platforms.unix;
  };
}
