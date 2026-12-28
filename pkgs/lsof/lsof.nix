# Stage 6: Apple's Darwin libproc dialect, configured for macOS 26 (Darwin 25).
# The released dproc.c reports channel and nexus descriptors as unknown types:
# the dialect Makefile lists dchannel.c and dnexus.c, but Apple ships neither.
# The build omits the dSYM and Apple's private datavault metadata entitlement.
{ lib, mkCmds, sources, toolchain }:

let
  dialect = "lsof/dialects/darwin/libproc";
in
mkCmds {
  pname = "lsof";
  src = sources.lsof;
  inherit toolchain;

  # The dialect Makefile and lib/Makefile.skel supply the source lists.
  sourceLists.lsof =
    map (f: "lsof/${f}.c") [ "arg" "main" "misc" "node" "print" "proc" "store" "usage" "util" ]
    ++ map (f: "${dialect}/${f}.c") [ "ddev" "dfile" "dmnt" "dnetpolicy" "dproc" "dsock" "dstore" ]
    ++ map (f: "lsof/lib/${f}.c") [
      "ckkv"
      "cvfs"
      "dvch"
      "fino"
      "isfn"
      "lkud"
      "pdvn"
      "prfp"
      "ptti"
      "rdev"
      "regex"
      "rmnt"
      "rnam"
      "rnch"
      "rnmh"
      "snpf"
    ];

  postPatch = ''
    # Mksrc puts dialect headers beside lsof.h, including lib's ../machine.h.
    for h in dlsof.h dproto.h machine.h; do
      ln -s dialects/darwin/libproc/$h lsof/$h
    done
    # Apple's build disables the kernel identity check and blanks build metadata.
    substituteInPlace ${dialect}/machine.h --replace-fail $'#define\tHASKERNIDCK\t1' '/* HASKERNIDCK disabled */'
    {
      echo '#define LSOF_CINFO "libproc-based"'
      for name in CC CCDATE CCFLAGS CCV HOST LDFLAGS LOGNAME SYSINFO USER; do
        printf '#define LSOF_%s ""\n' "$name"
      done
      sed 's/^\.ds VN \(.*\)$/#define LSOF_VERSION "\1"/' lsof/version
    } > lsof/version.h

    mkdir -p headers/rpc
    cp ${sources.Libinfo}/rpc.subproj/{auth,auth_unix,clnt,rpc,rpc_msg,svc,svc_auth,types,xdr,pmap_clnt,pmap_prot,pmap_rmt}.h headers/rpc/
  '';

  cflags = [ "-std=gnu11" "-Os" "-fno-common" "-Wno-deprecated-non-prototype" "-Iheaders" ];
  # Configure's Darwin libproc settings. strftime is exported by libc, so
  # there is no need to run Configure's target executable to detect it.
  defines = [ "DARWINV=2500" "HASIPv6" "HASUTMPX" "HAS_STRFTIME" ];
  ldflags = [ "-Wl,-dead_strip" ];

  tools.lsof = {
    installDir = "/usr/sbin";
    includes = [ "lsof" ]; # Keep the project's regex.h out of the system header search.
    man = { "lsof/lsof.8" = "/usr/share/man/man8/lsof.8"; };
    # The boot rootfs provides these in libsystem_info.
    allowUndefined = lib.genAttrs [
      "_clnt_create"
      "_endservent"
      "_gethostbyaddr"
      "_gethostbyname2"
      "_getpwnam"
      "_getpwuid"
      "_getrpcbynumber"
      "_getservbyname"
      "_getservbyport"
      "_getservent"
      "_setservent"
      "_xdr_pmaplist"
      "_xdr_void"
    ]
      (_: "system_info");
  };

  extraInstall = ''
    install -Dm644 lsof.plist "$out/usr/local/OpenSourceVersions/lsof.plist"
    mkdir -p "$out/usr/local/OpenSourceLicenses"
    {
      sed -n '/^License/,/\*\//p' lsof/00README
      printf '\nThe Darwin libproc dialect also carries this notice:\n\n'
      sed -n '6,34p' ${dialect}/dproc.c
      printf '\nThe RPC port lookup code also carries this notice:\n\n'
      sed -n '/Copyright (c) 1983, 1988, 1993/,/^\*\//p' lsof/print.c
    } > "$out/usr/local/OpenSourceLicenses/lsof.txt"
  '';
}
