{ pkgs, buildOCIEnv }:
{ zephyrVersion, zephyrHash, zephyrBlobs ? [], extraWestModules ? [], toolchainImageName, toolchainDigest, toolchainSha256 }:

let
  ociEnv = buildOCIEnv {
    imageName = toolchainImageName;
    imageDigest = toolchainDigest;
    sha256 = toolchainSha256;
  };

  westSource = import ../internal/west-source.nix { inherit pkgs; };
  wrapInOci = import ../internal/wrap-in-oci.nix { inherit pkgs; };

  # Fixed-Output Derivation for Zephyr source
  zephyrSource = westSource {
    name = "zephyr-source";
    version = zephyrVersion;
    hash = zephyrHash;

    nativeBuildInputs = [ pkgs.git (pkgs.python3.withPackages (ps: [ ps.west ps.requests ps.jsonschema ps.pyyaml ])) pkgs.cacert pkgs.wget ];

    # west init --mr does not accept a raw commit SHA (it passes it to
    # `git clone --branch`, which only understands refs), so clone the
    # manifest repository ourselves and pin it to the exact revision
    # (tag, branch, or 40-char SHA) before handing it to west.
    initPhase = ''
      git init zephyr
      cd zephyr
      git remote add origin https://github.com/zephyrproject-rtos/zephyr
      git fetch --depth 1 origin ${zephyrVersion}
      git checkout FETCH_HEAD
      cd ..
      west init -l zephyr
    '';

    # Inject extra west modules (e.g. wolfssl, wolfssh) into the manifest
    # before running west update so they are fetched deterministically.
    preUpdate = pkgs.lib.optionalString (extraWestModules != []) ''
      python3 ${./inject-modules.py} zephyr/west.yml '${builtins.toJSON extraWestModules}'
    '';

    # Fetch requested blobs
    postUpdate = ''
      for blob in ${pkgs.lib.escapeShellArgs zephyrBlobs}; do
        west blobs fetch "$blob"
      done
    '';
  };

in
pkgs.mkShell {
  nativeBuildInputs = [
    ociEnv
    (wrapInOci {
      name = "west";
      containerSetup = ''
        export PATH=/opt/python/venv/bin:$PATH
        export ZEPHYR_TOOLCHAIN_VARIANT=zephyr
        export ZEPHYR_SDK_INSTALL_DIR=$(ls -d /opt/toolchains/zephyr-sdk-* 2>/dev/null | head -n1)
      '';
      fallback = "${(pkgs.python3.withPackages (ps: [ ps.west ps.requests ps.jsonschema ]))}/bin/west";
    })
  ];

  ZEPHYR_BASE = "${zephyrSource}/zephyr";
  ZEPHYR_TOOLCHAIN_VARIANT = "zephyr";
}
