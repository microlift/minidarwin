# Stage 6: less.xcodeproj -- less (also installed as more), lessecho and
# lesskey (see ../cmds/mk-cmds.nix). man(1) pages through less, and apropos(1)
# and whatis(1) through more.
#
# As elsewhere in the tree, man pages are not gzipped, and more.1 is a link.
# Not reproduced: the OpenSourceVersions/OpenSourceLicenses files.
{ mkCmds
, sources
, toolchain
, ncurses
}:

mkCmds {
  pname = "less";
  src = sources.less;
  inherit toolchain;
  sourceLists = import ./less-sources.nix;

  tools = {
    less = {
      defines = [ ''SYSDIR="/etc"'' ''BINDIR="/usr/bin"'' ];
      libraries = [{ pkg = ncurses; l = "ncurses"; }];
      man = { "less.1" = "/usr/share/man/man1/less.1"; };
      # The `default` aggregate's script phase. main.c looks at the name.
      links = {
        "/usr/bin/more" = "/usr/bin/less";
        "/usr/share/man/man1/more.1" = "/usr/share/man/man1/less.1";
      };
    };
    lessecho = { man = { "lessecho.1" = "/usr/share/man/man1/lessecho.1"; }; };
    lesskey = { man = { "lesskey.1" = "/usr/share/man/man1/lesskey.1"; }; };
  };

  # Project-level Release settings (less.xcodeproj, BSD.xcconfig).
  cflags = [
    "-std=gnu99" # GCC_C_LANGUAGE_STANDARD
    "-Os" # GCC_OPTIMIZATION_LEVEL (Release default)
    "-I." # HEADER_SEARCH_PATHS; defines.h
  ];
  defines = [ ];
  ldflags = [ "-Wl,-dead_strip" ]; # DEAD_CODE_STRIPPING
}
