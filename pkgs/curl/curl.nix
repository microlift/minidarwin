# curl-160 from the macOS 26 source set. Like Apple's build, it uses LibreSSL
# for TLS; Secure Transport is not yet in MiniDarwin. No libpsl or GSSAPI.
#
# libcurl.4.dylib has Apple's install name, versions and libcurl.3 link, and
# curl(1) loads it, as on macOS. libcurl.a, which macOS does not ship, is kept
# for static consumers.
{ lib, mkDarwinPackage, sources, toolchain, gnumake, perl, libressl, zlib }:

let
  sslInclude = "${libressl}/usr/local/libressl/include";
  sslLib = "${libressl}/usr/lib";

  allowUndefined = {
    "_gethostbyname" = "system_info";
    "_getaddrinfo" = "system_info";
    "_freeaddrinfo" = "system_info";
    "_gai_strerror" = "system_info";
    # openssl.c's have_openssl(), Apple's OpenSSL-or-Secure-Transport probe.
    "_dlsym" = "dyld";
  };
in

mkDarwinPackage {
  pname = "curl";
  version = lib.removePrefix "curl-" sources.curl.rev;
  src = sources.curl;
  inherit toolchain;
  nativeBuildInputs = [ gnumake perl ];
  passthru.allowUndefined = allowUndefined;

  postPatch = ''
    # Build-time generators only; none is installed.
    patchShebangs --build curl/scripts
    # Configure assumes all three Apple frameworks exist on macOS. They are
    # not part of the current MiniDarwin SDK.
    substituteInPlace curl/configure \
      --replace-fail 'build_for_macos="yes"' 'build_for_macos="no"'
    substituteInPlace curl/lib/curl_setup.h \
      --replace-fail '#    define CURL_MACOS_CALL_COPYPROXIES 1' \
        '/* SystemConfiguration is not available in MiniDarwin. */'
    # libtool would link the dylib with -undefined dynamic_lookup, hiding holes.
    substituteInPlace curl/configure \
      --replace-fail "_lt_dar_allow_undefined='\$wl-undefined \''${wl}dynamic_lookup'" \
        "_lt_dar_allow_undefined="
    # xcconfigs/libcurl-version.xcconfig: Apple keeps compatibility version 7
    # rather than libtool's, which grows with every added function.
    substituteInPlace curl/ltmain.sh \
      --replace-fail 'verstring="-compatibility_version $minor_current -current_version $minor_current.$revision"' \
        'verstring="-compatibility_version 7 -current_version 9"'
    # Select curl's bundled SHA-256 implementation instead of CommonCrypto.
    substituteInPlace curl/lib/sha256.c \
      --replace-fail '#elif (defined(__MAC_OS_X_VERSION_MAX_ALLOWED) && ' \
        '#elif 0 && (defined(__MAC_OS_X_VERSION_MAX_ALLOWED) && '
  '';

  configurePhase = ''
    runHook preConfigure
    cd curl
    export CPPFLAGS="-I${sslInclude} -I${zlib}/usr/include"
    # The Makefile links curl(1) with libcurl's own libraries too, which it
    # does not use.
    export CURL_LDFLAGS_BIN=-Wl,-dead_strip_dylibs
    export LDFLAGS="-L${sslLib} -L${zlib}/usr/lib ${lib.concatStringsSep " " (map (s: "-Wl,-U,${s}") (lib.attrNames allowUndefined))}"
    export PKG_CONFIG=false
    export ac_cv_func_gethostbyname=yes
    # lld's version string says GNU, but this is its Mach-O linker.
    export lt_cv_prog_gnu_ld=no
    ./configure \
      --build=x86_64-unknown-linux-gnu \
      --host=${toolchain.targetArch}-apple-darwin \
      --prefix=/usr \
      --enable-shared \
      --enable-static \
      --with-openssl \
      --with-ca-bundle=/etc/ssl/cert.pem \
      --without-ca-path \
      --with-zlib \
      --without-brotli \
      --without-zstd \
      --without-libpsl \
      --without-libidn2 \
      --without-nghttp2 \
      --without-ngtcp2 \
      --without-nghttp3 \
      --without-librtmp \
      --without-gssapi \
      --disable-ldap \
      --disable-ldaps \
      --disable-manual
    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild
    make -j''${NIX_BUILD_CORES:-1}
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    make install DESTDIR=$out
    # xcscripts/link_dylibs.sh's legacy name.
    ln -s libcurl.4.dylib $out/usr/lib/libcurl.3.dylib
    # curl-config exposes the configure-time compiler path in --cc and
    # --configure. It must describe the target tool, not the Nix store input.
    substituteInPlace $out/usr/bin/curl-config --replace-fail "$CC" cc
    # Replace build-time LibreSSL search paths with their target paths.
    for f in $out/usr/bin/curl-config $out/usr/lib/pkgconfig/libcurl.pc $out/usr/lib/libcurl.la; do
      substituteInPlace $f \
        --replace-quiet "-I${sslInclude}" "-I/usr/local/libressl/include" \
        --replace-quiet "-L${sslLib}" "-L/usr/lib" \
        --replace-quiet "-I${zlib}/usr/include" "-I/usr/include" \
        --replace-quiet "-L${zlib}/usr/lib" "-L/usr/lib"
    done
    if grep -rlE '${libressl}|${zlib}' $out; then
      echo "curl: store path of a library leaked into the output" >&2
      exit 1
    fi
    if grep -rlE 'lib(crypto|ssl)\.0\.9\.8|openssl-0\.9\.8' $out; then
      echo "curl: legacy OpenSSL reference leaked into the output" >&2
      exit 1
    fi
    cryptoName=$($OTOOL -D ${libressl}/usr/lib/libcrypto.dylib | tail -n 1)
    sslName=$($OTOOL -D ${libressl}/usr/lib/libssl.dylib | tail -n 1)
    loads() { $OTOOL -L "$1" | tail -n +2 | awk '{ print $1 }' | sort | tr '\n' ' '; }
    want() { # file expected...
      local f=$1; shift
      local expected=$(printf '%s\n' "$@" | sort | tr '\n' ' ')
      if [ "$(loads $f)" != "$expected" ]; then
        echo "curl: $f: unexpected load commands: $(loads $f)" >&2
        exit 1
      fi
      md_verify_pure $f
      md_verify_signed $f
    }
    dylib=$out/usr/lib/libcurl.4.dylib
    want $dylib /usr/lib/libcurl.4.dylib /usr/lib/libSystem.B.dylib /usr/lib/libz.1.dylib "$cryptoName" "$sslName"
    want $out/usr/bin/curl /usr/lib/libcurl.4.dylib /usr/lib/libSystem.B.dylib
    if ! $OTOOL -L $dylib | grep -qF '/usr/lib/libcurl.4.dylib (compatibility version 7.0.0, current version 9.0.0)'; then
      echo "curl: libcurl.4.dylib does not have Apple's versions" >&2
      exit 1
    fi
    # The public API, whole and alone.
    sed -n 's/^\(curl_[a-z0-9_]*\).*/_\1/p' libcurl.def | sort > expected.exports
    $NM -gU $dylib | awk '{ print $NF }' | sort > actual.exports
    if ! diff expected.exports actual.exports >&2; then
      echo "curl: libcurl.4.dylib's exports differ from libcurl.def" >&2
      exit 1
    fi
    # Headers and archive for both kinds of consumer.
    for f in include/curl/curl.h lib/libcurl.a lib/libcurl.dylib lib/pkgconfig/libcurl.pc; do
      [ -e $out/usr/$f ] || { echo "curl: missing $f" >&2; exit 1; }
    done
    runHook postInstall
  '';

  meta.description = "Apple's curl and libcurl (shared and static), with LibreSSL and zlib";
}
