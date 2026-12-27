# Apple's patched Perl 5.34.1. The release contains the upstream tarball and
# Apple's source edits; GNUmakefile's preparation target applies those edits.
#
# Configure learns about a system by running programs on it, and the build runs
# the miniperl it has just made. A target binary cannot run here, so Configure's
# answers are recorded, in config.sh and config-<arch>.sh, and the programs the
# build runs are perlBootstrap's.
#
# The answers were taken from the Config_heavy.pl of the v21 release, which a
# macOS host configured with
#   -Dprefix=/usr -Dprivlib=/usr/lib/perl5/5.34 -Darchlib=/usr/lib/perl5/5.34/darwin
#   -Dlibswanted=c_s -Uusedl -Uuseshrplib -Uuseithreads (all: config_args),
# then stripped of that host's name, user, time and kernel version: osvers is
# the target kernel's. A change to the flags or allowUndefined below that
# Configure would see has to be made there too.
{ lib, mkDarwinPackage, sources, toolchain, targetArch, gnumake, perl, perlBootstrap, ed, python3 }:

let
  allowUndefined =
    lib.genAttrs
      (map (s: "_${s}") [
        "acos"
        "asin"
        "atan"
        "atan2"
        "cos"
        "cosh"
        "exp"
        "exp2"
        "fmod"
        "frexp"
        "ldexp"
        "log"
        "log10"
        "modf"
        "pow"
        "sin"
        "sinh"
        "tan"
        "tanh"
      ])
      (_: "system_m") //
    lib.genAttrs
      (map (s: "_${s}") [
        "getgrgid"
        "getgrnam"
        "getpwnam"
        "getpwuid"
      ])
      (_: "system_info");
in
mkDarwinPackage {
  pname = "perl";
  version = "5.34.1-apple-${lib.removePrefix "perl-" sources.perl.rev}";
  src = sources.perl;
  inherit toolchain;
  nativeBuildInputs = [ gnumake perl ed python3 ];
  passthru.allowUndefined = allowUndefined;

  configurePhase = ''
    runHook preConfigure
    source ${./prepare.sh}
    md_prepare_perl
    cd prepared/perl
    # Configure's answers, with this build's tools in place of the target's.
    python3 ${./target-config.py} ${./config.sh} ${./. + "/config-${targetArch}.sh"} > config.sh \
      cc="$CC" cpprun="$CC -E" cppstdin="$CC -E" \
      full_ar="$AR" ranlib="$RANLIB" \
      usrinc=${toolchain.sysroot}/usr/include \
      timeincl="${toolchain.sysroot}/usr/include/sys/time.h " \
      libpth=${toolchain.sysroot}/usr/lib \
      hostperl=${perlBootstrap}/bin/miniperl \
      hostgenerate=${perlBootstrap}/bin/generate_uudmap
    awk '/^#define[ \t]+PERL_/ { printf "%s=%s\n", $2, $3 }' patchlevel.h >> config.sh
    printf "PERL_PATCHLEVEL=${"''"}\nPERL_CONFIG_SH=true\n" >> config.sh
    # Cwd takes cwd() from a pwd in /bin or /usr/bin, which a build may not
    # have; miniperl has getcwd(3) itself.
    substituteInPlace write_buildcustomize.pl \
      --replace-fail "\\\$^O = '\$osname';" \
        "\\\$^O = '\$osname'; *Cwd::cwd = \\\\&Internals::getcwd;"
    sh Configure -S
    # Makefile.SH knows hostperl, but not in its darwin case: the recipe it has
    # for other systems.
    substituteInPlace Makefile \
      --replace-fail '$& $(miniperl_objs) write_buildcustomize.pl' \
        '$& write_buildcustomize.pl' \
      --replace-fail '$(CC) $(CLDFLAGS) $(NAMESPACEFLAGS) -o $(MINIPERL_EXE) \
    	    $(miniperl_objs) $(libs)' \
        '$(LNS) $(HOST_PERL) $(MINIPERL_EXE)' \
      --replace-fail '$(MINIPERL) -f write_buildcustomize.pl' \
        "\$(MINIPERL) -f write_buildcustomize.pl osname darwin"
    # Configure's cross probes can leave these literal "undef" tokens in
    # config.h; absent byte layouts must be undefined preprocessor macros.
    sed -i \
      -e 's/^#define LONGDBLINFBYTES undef/#undef LONGDBLINFBYTES/' \
      -e 's/^#define LONGDBLNANBYTES undef/#undef LONGDBLNANBYTES/' \
      config.h
    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild
    # Time::HiRes otherwise runs its probes, and drops what they test when they
    # fail to run; without that, a probe that links passes.
    export TIME_HIRES_DONT_RUN_PROBES=1
    make -j''${NIX_BUILD_CORES:-1} perl
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 perl $out/usr/bin/perl
    mkdir -p $out/usr/lib/perl5/5.34
    cp -R lib/. $out/usr/lib/perl5/5.34/
    # XS extensions are linked into the interpreter, not loaded from these
    # build-time archives. Keep their Perl wrappers and metadata.
    find $out/usr/lib/perl5/5.34 -name '*.a' -delete
    # The build's own state, which records its time and directory: miniperl's
    # @INC, the Unicode tables' dependency list, and each extension's libraries.
    rm $out/usr/lib/perl5/5.34/buildcustomize.pl $out/usr/lib/perl5/5.34/unicore/mktables.lst
    find $out/usr/lib/perl5/5.34 -name extralibs.ld -delete
    # Config is installed for scripts, so describe target paths rather than
    # embedding the build toolchain and SDK's Nix store paths in the rootfs.
    export MD_PERL_OUT="$out"
    python3 - <<'PY'
    from pathlib import Path
    import os, re

    root = Path(os.environ["MD_PERL_OUT"]) / "usr/lib/perl5/5.34"
    for name in ("Config.pm", "Config_heavy.pl", "Config.pod"):
        path = root / name
        contents = path.read_text()
        contents = contents.replace("${toolchain.sysroot}", "")
        # The installed perl was not cross-compiled as far as a script can tell.
        contents = re.sub(r"(?m)^(hostperl|hostgenerate)='.*'$", r"\1='''", contents)
        contents = re.sub(r"/nix/store/[a-z0-9]{32}-[^/\s'\"]+", "/usr", contents)
        if "/nix/store/" in contents:
            raise RuntimeError(f"build path remains in {path}")
        path.write_text(contents)
    PY
    install -Dm644 ../../fix/perl.1 $out/usr/share/man/man1/perl.1

    # shasum, what utils/shasum.PL extracts: a shell-safe header from the
    # target's config.sh, then cpan/Digest-SHA/shasum verbatim. Done here
    # rather than by running the .PL: the host perl cannot load the target's
    # Config.pm, and miniperl is a target binary. Digest::SHA and everything
    # the script uses are static extensions of the interpreter above.
    # Apple's mergebin hardlinks shasum5.34 to it; the rootfs has no
    # hardlinks, so it is a relative symlink.
    cfg() { sed -n "s/^$1='\(.*\)'\$/\1/p" config.sh; }
    startperl=$(cfg startperl) perlpath=$(cfg perlpath)
    [ "$startperl" = "#!/usr/bin/perl" ] && [ "$perlpath" = /usr/bin/perl ] || {
      echo "perl: unexpected startperl/perlpath: $startperl $perlpath" >&2; exit 1; }
    [ "$(cfg eunicefix)" = ":" ] || { echo "perl: eunicefix is not ':'" >&2; exit 1; }
    {
      printf '%s\n' "$startperl"
      printf '    eval '"'"'exec %s -S $0 ''${1+"$@"}'"'"'\n' "$perlpath"
      printf '\tif 0; # ^ Run only under a shell\n'
      cat cpan/Digest-SHA/shasum
    } > shasum
    install -Dm755 shasum $out/usr/bin/shasum
    ln -s shasum $out/usr/bin/shasum5.34

    md_verify_pure $out/usr/bin/perl
    md_verify_signed $out/usr/bin/perl
    runHook postInstall
  '';

  meta.description = "Apple's Perl 5.34 interpreter";
}
