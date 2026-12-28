# Stage 6: libiconv.xcodeproj (Release) -- /usr/lib/libiconv.2.dylib, the
# libcharset.1.dylib it re-exports, the encoding and mapping modules it dlopens
# from /usr/lib/i18n (the `iconv_modules` aggregate), and /usr/bin/iconv, with
# their headers, man pages and the /usr/share/i18n tables.
#
# The tables (i18n/) are installed as they are checked in, as
# install-i18n.sh does; generate-i18n.sh is what made them from the csmapper/
# and esdb/ sources. The mkesdb and mkcsmapper it uses are not built: Apple
# installs them to /usr/local/bin, for the internal SDK only.
#
# Not reproduced: the Private headers (citrus_*.h, iconv-internal.h) and the
# OpenSourceVersions/OpenSourceLicenses files.
{ lib
, mkDarwinPackage
, sources
, toolchain
}:

let
  sourceLists = import ./libiconv-sources.nix;
  modules = lib.attrNames (removeAttrs sourceLists [ "libiconv" "charset" "iconv" ]);

  # base.xcconfig
  cflags = [
    "-Os"
    "-Wformat-nonliteral" # OTHER_CFLAGS
    "-Werror" # GCC_TREAT_WARNINGS_AS_ERRORS
  ];

  # lib.xcconfig's LIB_GCC_PREPROCESSOR_DEFINITIONS.
  libDefines = [ "HAVE_CONFIG_H" "BUILDING_DLL" "ENABLE_RELOCATABLE" "IN_LIBRARY" "NO_XMALLOC" "PIC" ];

  # The libiconv target's own.
  iconvDefines = libDefines ++ [
    "BUILDING_LIBICONV"
    "relocate=libiconv_relocate"
    "set_relocation_prefix=libiconv_set_relocation_prefix"
    ''_PATH_I18NMODULE="/usr/lib/i18n"''
    ''_PATH_ESDB="/usr/share/i18n/esdb"''
    ''_PATH_CSMAPPER="/usr/share/i18n/csmapper"''
  ];

  # Imports the plain tree does not define; the runtime tree does.
  charsetHoles = {
    "_os_variant_has_internal_content" = "system_darwin"; # LIBCHARSET_CODESET, internal builds only
  };
  iconvHoles = lib.genAttrs [ "_dlopen" "_dlsym" "_dlclose" "_dlerror" ] (_: "dyld"); # citrus_module.c
  holeFlags = holes: lib.escapeShellArgs (map (s: "-Wl,-U,${s}") (lib.attrNames holes));

  # Xcode's header map finds the project's headers by name (UTF8MAC includes
  # UTF8's).
  headerDirs = lib.unique (map dirOf (lib.concatLists (lib.attrValues sourceLists)));

  compile = { target, std, defines }: ''
    md_log "libiconv: ${target}"
    md_compile $PWD/obj/${target} "$CC" -std=${std} ${lib.escapeShellArgs cflags} \
      ${lib.escapeShellArgs (map (d: "-D${d}") defines)} \
      -Icitrus -Ilibcharset -isystem md-include \
      ${lib.concatMapStringsSep " " (d: "-iquote ${d}") headerDirs} \
      -- ${lib.concatMapStringsSep " " (f: "$PWD/${f}") sourceLists.${target}}
  '';
in

mkDarwinPackage {
  pname = "libiconv";
  version = lib.removePrefix "libiconv-" sources.libiconv.rev;

  src = sources.libiconv;
  inherit toolchain;

  passthru.allowUndefined = charsetHoles // iconvHoles; # for rootfs closure check
  passthru.installName = "/usr/lib/libiconv.2.dylib";

  buildPhase = ''
    runHook preBuild

    export MD_SRCROOT=$PWD
    # libcharset.c includes Libc's <os/variant_private.h>, which the SDK lacks.
    install -Dm644 ${sources.Libc}/os/variant_private.h md-include/os/variant_private.h
    mkdir -p lib i18n-modules

    ${compile { target = "charset"; std = "gnu11"; defines = libDefines; }}
    MD_COMPAT_VERSION=1 MD_CURRENT_VERSION=1 \
      md_dylib lib/libcharset.1.dylib /usr/lib/libcharset.1.dylib obj/charset \
        ${holeFlags charsetHoles} -lSystem
    ln -s libcharset.1.dylib lib/libcharset.dylib

    ${compile { target = "libiconv"; std = "c99"; defines = iconvDefines; }}
    MD_COMPAT_VERSION=7 MD_CURRENT_VERSION=7 \
      md_dylib lib/libiconv.2.dylib /usr/lib/libiconv.2.dylib obj/libiconv \
        -Llib -Wl,-reexport-lcharset ${holeFlags iconvHoles} -lSystem
    ln -s libiconv.2.dylib lib/libiconv.dylib

    ${lib.concatMapStringsSep "\n" (m: ''
      ${compile { target = m; std = "gnu11"; defines = libDefines; }}
      MD_COMPAT_VERSION=1 MD_CURRENT_VERSION=1 \
        md_dylib i18n-modules/lib${m}.dylib /usr/lib/i18n/lib${m}.dylib obj/${m} \
          -Llib -liconv -lSystem
    '') modules}

    ${compile { target = "iconv"; std = "gnu89"; defines = [ "HAVE_CONFIG_H" "DEPENDS_ON_LIBICONV" ]; }}
    "$CC" -o iconv.out $(find obj/iconv -name '*.o') -Llib -liconv

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/usr/lib/i18n $out/usr/include $out/usr/share/man/man{1,3}
    cp -P lib/*.dylib $out/usr/lib/
    cp i18n-modules/*.dylib $out/usr/lib/i18n/
    install -Dm755 iconv.out $out/usr/bin/iconv
    install -m644 citrus/iconv.h libcharset/libcharset.h libcharset/localcharset.h $out/usr/include/
    install -m644 iconv/iconv.1 $out/usr/share/man/man1/
    for m in __iconv_get_list iconv_canonicalize iconv iconvctl iconvlist; do
      install -m644 citrus/$m.3 $out/usr/share/man/man3/
    done
    mkdir -p $out/usr/share/i18n
    cp -R --no-preserve=mode i18n/csmapper i18n/esdb $out/usr/share/i18n/

    loads() { $OTOOL -L "$1" | tail -n +2 | awk '{ print $1 }' | grep -vx -- "''${1#$out}" | sort -u | tr '\n' ' '; }
    want() { # file expected
      md_verify_pure "$1"
      md_verify_signed "$1"
      [ "$(loads "$1")" = "$2" ] || { echo "libiconv: $1 links $(loads "$1"), expected $2" >&2; exit 1; }
    }
    want $out/usr/lib/libcharset.1.dylib "/usr/lib/libSystem.B.dylib "
    want $out/usr/lib/libiconv.2.dylib "/usr/lib/libSystem.B.dylib /usr/lib/libcharset.1.dylib "
    want $out/usr/bin/iconv "/usr/lib/libSystem.B.dylib /usr/lib/libiconv.2.dylib "

    md_verify_reexports $out/usr/lib/libiconv.2.dylib /usr/lib/libcharset.1.dylib
    md_verify_symbols $out/usr/lib/libcharset.1.dylib _locale_charset _libcharset_set_relocation_prefix
    # iconv.h's. GNU libiconv's libiconv_* names are not among them on macOS.
    md_verify_symbols $out/usr/lib/libiconv.2.dylib \
      _iconv _iconv_open _iconv_close _iconv_open_into _iconvctl _iconvlist _iconv_canonicalize \
      ___iconv ___iconv_get_list ___iconv_free_list __libiconv_version _libiconv_set_relocation_prefix

    # citrus_module.c finds a module's entry point by name, from the module's.
    for m in ${lib.escapeShellArgs modules}; do
      f=$out/usr/lib/i18n/lib$m.dylib
      want $f "/usr/lib/libSystem.B.dylib /usr/lib/libiconv.2.dylib "
      case $m in
        mapper_*) entry="__citrus_''${m}_mapper_getops" ;;
        iconv_*) entry="__citrus_''${m}_iconv_getops" ;;
        *) entry="__citrus_''${m}_stdenc_getops" ;;
      esac
      md_verify_symbols $f "$entry"
    done
    # Every module the tables name must be one that is installed.
    for m in $(awk '!/^#/ && NF >= 2 { print $2 }' $out/usr/share/i18n/csmapper/mapper.dir | sort -u); do
      [ -e "$out/usr/lib/i18n/libmapper_''${m#mapper_}.dylib" ] || {
        echo "libiconv: mapper.dir names $m, which has no module" >&2; exit 1; }
    done

    # A declared hole no longer imported is stale.
    for f in libcharset.1 libiconv.2; do $NM -u $out/usr/lib/$f.dylib; done | awk '{ print $NF }' | sort -u > imports
    for s in ${lib.escapeShellArgs (lib.attrNames (charsetHoles // iconvHoles))}; do
      grep -qx -- "$s" imports || {
        echo "libiconv: declares $s absent but does not import it" >&2
        exit 1; }
    done

    runHook postInstall
  '';

  meta.description = "libiconv.2.dylib, its libcharset, encoding modules and tables, and iconv(1)";
}
