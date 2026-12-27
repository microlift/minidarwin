# nixpkgs' Swift compiler without the build machine's libc.
#
# Off Darwin, nixpkgs' swift-frontend reads the libc flags of the clang wrapper
# installed beside it and appends them to the Clang importer's for every
# target, so a header the SDK lacks would be found in glibc instead of being
# reported missing. The frontend locates that wrapper from its own executable's
# directory: here, that directory has no clang.
{ lib, runCommand, swift }:

runCommand "swift-target-only-${lib.getVersion swift}"
{
  inherit (swift) version;
  meta = { inherit (swift.meta) platforms license; mainProgram = "swiftc"; };
} ''
  mkdir -p $out/bin
  # Copies: a symlink would lead the executables back to their neighbor.
  cp -L ${swift}/bin/swift-frontend ${swift}/bin/swift-driver $out/bin/
  ln -s swift-driver $out/bin/swiftc
  for d in include lib share; do ln -s ${swift}/$d $out/$d; done
''
