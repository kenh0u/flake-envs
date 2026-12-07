# Fixed-output derivation for a west workspace source tree.
#
# Shared by the Zephyr and NCS environments: both fetch a west manifest,
# run `west update`, and then have to scrub everything that would make the
# resulting tree non-reproducible or break inside the read-only Nix store
# (.git directories, __pycache__ files with embedded mtimes, CMake scripts
# that reference .git paths, and file mtimes).
{ pkgs }:
{
  # Derivation name prefix; the full name becomes "<name>-<version>".
  name,
  version,
  # Fixed-output hash of the resulting source tree.
  hash,
  nativeBuildInputs ? [ ],
  # Shell fragment that creates the west workspace in $out
  # (e.g. `west init -m <url> --mr <rev>` or a manual git fetch + `west init -l`).
  initPhase,
  # Shell fragment run after initPhase, before `west update`
  # (e.g. injecting extra modules into the manifest).
  preUpdate ? "",
  # Shell fragment run after `west update`, before cleanup
  # (e.g. `west blobs fetch`, manifest resolution).
  postUpdate ? "",
  # Shell fragment run after the common cleanup (e.g. extra sed patterns).
  extraCleanup ? "",
}:
pkgs.stdenv.mkDerivation {
  name = "${name}-${version}";
  outputHashMode = "recursive";
  outputHashAlgo = "sha256";
  outputHash = hash;

  inherit nativeBuildInputs;

  phases = [ "buildPhase" ];
  buildPhase = ''
    export HOME=$TMPDIR
    mkdir -p $out
    cd $out
    ${initPhase}
    ${preUpdate}
    west update
    ${postUpdate}
    west config zephyr.base zephyr
    find . -name ".git" -type d -exec rm -rf {} + || true
    # west imports SDK python helpers on the fly in some flows, leaving
    # __pycache__/*.pyc files whose embedded source-mtime makes the FOD
    # hash non-reproducible. Drop them; cmake regenerates any it needs.
    find . -type d -name "__pycache__" -exec rm -rf {} + || true
    find . -type f -name "*.cmake" -exec sed -i -e 's/''${ABSOLUTE_GIT_DIR}\/index//g' -e 's/''${ABSOLUTE_GIT_DIR}//g' -e 's/''${ZEPHYR_BASE}\/.git//g' {} + || true
    ${extraCleanup}
    # Determinize mtimes and directory entry order so the FOD hash is
    # stable across rebuilds. git clone/fetch stamps files with the
    # current time, which would otherwise make the output non-reproducible.
    find $out -print0 | sort -z | xargs -0 touch -h -d @1 --
  '';
}
