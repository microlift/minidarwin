# Upstream mandoc's /usr/bin/mandoc, the formatter man(1) runs. macOS ships
# mandoc too, but Apple does not publish its fork.
#
# Only mandoc itself and the manuals of it and its input languages are
# installed. Upstream's man, apropos, whatis and makewhatis are not:
# those are Apple's own (../man, ../doc-cmds). Nor are demandoc and soelim,
# which nothing here runs.
#
# There is no sandbox_init(3): libsandbox is closed source, so mandoc does not
# confine itself.
{ lib, mkDarwinPackage, sources, toolchain, gnumake, zlib }:

let
  # ./configure compiles and *runs* a probe for each of these, which a cross
  # build cannot do, so every one is answered here, from Darwin's Libc.
  have = {
    WFLAG = 1;
    ATTRIBUTE = 1;
    CMSG = 1;
    DIRENT_NAMLEN = 1;
    EFTYPE = 1;
    ENDIAN = 0; # <endian.h> has no be32toh() in this SDK; ntohl() is used
    SYS_ENDIAN = 0;
    ERR = 1;
    FTS = 1; # its compare function takes no const (FTS_COMPARE_CONST)
    GETLINE = 1;
    GETSUBOPT = 1;
    ISBLANK = 1;
    LESS_T = 1;
    MKDTEMP = 1;
    MKSTEMPS = 1;
    NANOSLEEP = 1;
    NTOHL = 1;
    O_DIRECTORY = 1;
    OHASH = 0;
    PATH_MAX = 1;
    PLEDGE = 0;
    PROGNAME = 1;
    REALLOCARRAY = 0; # private to libsystem_malloc
    RECALLOCARRAY = 0;
    RECVMSG = 1;
    REWB_BSD = 1; # regex(3) has [[:<:]]
    REWB_SYSV = 0; # ... and no \<
    SANDBOX_INIT = 0;
    STRCASESTR = 1;
    STRINGLIST = 1;
    STRLCAT = 1;
    STRLCPY = 1;
    STRNDUP = 1;
    STRPTIME = 1;
    STRSEP = 1;
    STRTONUM = 1;
    VASPRINTF = 1;
    WCHAR = 1;
  };

  manuals = {
    man1 = [ "mandoc.1" ];
    man7 = [ "eqn.7" "man.7" "mandoc_char.7" "mdoc.7" "roff.7" "tbl.7" ];
  };
in

mkDarwinPackage {
  pname = "mandoc";
  version = "1.14.6";
  src = sources.mandoc;
  inherit toolchain;
  nativeBuildInputs = [ gnumake ];

  configurePhase = ''
    runHook preConfigure
    cat > configure.local <<EOF
    CC="$CC"
    AR="$AR"
    CFLAGS="-Os -I${zlib}/usr/include"
    LDFLAGS="-L${zlib}/usr/lib -Wl,-dead_strip"
    STATIC=" "
    OSENUM=MANDOC_OS_OTHER
    UTF8_LOCALE=en_US.UTF-8
    BINM_PAGER=less
    MANPATH_BASE=/usr/share/man
    MANPATH_DEFAULT=/usr/share/man:/usr/local/share/man
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (n: v: "HAVE_${n}=${toString v}") have)}
    EOF
    ./configure
    if grep -E '^(partial )?result of ' config.log; then
      echo "mandoc: configure probed the target; answer it in configure.local" >&2
      exit 1
    fi
    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild
    make -j''${NIX_BUILD_CORES:-1} mandoc
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 mandoc $out/usr/bin/mandoc
    ${lib.concatStringsSep "\n" (lib.concatLists (lib.mapAttrsToList
      (dir: map (m: "install -Dm644 ${m} $out/usr/share/man/${dir}/${m}")) manuals))}
    install -Dm644 LICENSE $out/usr/share/licenses/mandoc/LICENSE

    md_verify_pure $out/usr/bin/mandoc
    md_verify_signed $out/usr/bin/mandoc
    deps=$($OTOOL -L $out/usr/bin/mandoc | tail -n +2 | awk '{ print $1 }' | sort -u | tr '\n' ' ')
    if [ "$deps" != "/usr/lib/libSystem.B.dylib /usr/lib/libz.1.dylib " ]; then
      echo "mandoc: links $deps, expected libSystem and libz" >&2
      exit 1
    fi
    runHook postInstall
  '';

  meta.description = "mandoc, the manual page formatter man(1) runs";
}
