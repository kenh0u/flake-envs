{ pkgs, buildOCIEnv }:
{ ncsVersion, ncsHash, toolchainImageName, toolchainDigest, toolchainSha256 }:

let
  ociEnv = buildOCIEnv {
    imageName = toolchainImageName;
    imageDigest = toolchainDigest;
    sha256 = toolchainSha256;
  };

  westSource = import ../internal/west-source.nix { inherit pkgs; };
  wrapInOci = import ../internal/wrap-in-oci.nix { inherit pkgs; };

  # Fixed-Output Derivation for NCS source
  ncsSource = westSource {
    name = "ncs-source";
    version = ncsVersion;
    hash = ncsHash;

    nativeBuildInputs = [ pkgs.git pkgs.python3Packages.west pkgs.cacert ];

    initPhase = ''
      west init -m https://github.com/nrfconnect/sdk-nrf --mr ${ncsVersion}
    '';

    postUpdate = ''
      west manifest --resolve > resolved.yml
      cp resolved.yml nrf/west.yml
    '';

    extraCleanup = ''
      find . -type f -name "*.cmake" -exec sed -i -e 's/''${NRF_DIR}\/.git\/index//g' {} + || true
    '';
  };

in
pkgs.mkShell {
  nativeBuildInputs = [
    ociEnv
    (wrapInOci {
      name = "west";
      containerSetup = ''
        . /opt/toolchain-env.sh
      '';
      fallback = "${pkgs.python3Packages.west}/bin/west";
    })
  ];

  ZEPHYR_BASE = "${ncsSource}/zephyr";
  ZEPHYR_SDK_INSTALL_DIR = "/opt/zephyr-sdk";
  ZEPHYR_TOOLCHAIN_VARIANT = "zephyr";
}
