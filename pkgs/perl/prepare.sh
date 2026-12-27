# Unpack the release into prepared/perl with Apple's edits: what GNUmakefile's
# target for the project directory does. Run from the source root.
md_prepare_perl() {
  mkdir -p prepared
  cp -R 5.34/. prepared/
  chmod -R u+w prepared
  substituteInPlace prepared/GNUmakefile \
    --replace-fail 'mv $(PROJVERS) $(PROJECT) && \' \
      'mv $(PROJVERS) $(PROJECT) && chmod -R u+w $(PROJECT) && \'
  # No rule of this target reads RC_ARCHS; it only stops a call to arch(1).
  make -C prepared -f GNUmakefile \
    SRCROOT="$PWD/prepared" OBJROOT="$PWD/prepared" RC_ARCHS=none \
    "$PWD/prepared/perl"
  # Apple's rootless integration needs private libsystem headers and the
  # closed sandbox library. Retain the other Apple and security fixes.
  patch -R -d prepared/perl -p1 < prepared/fix/perl-rootless-v2.patch
  patch -R -d prepared/perl -p1 < prepared/fix/perl-rootless-check-fd.patch
}
