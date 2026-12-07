{ pkgs, buildOCIEnv }:
{ ncsVersion, ncsHash, toolchainImageName, toolchainDigest, toolchainSha256 }:

let

  ociEnv = buildOCIEnv {
    imageName = toolchainImageName;
    imageDigest = toolchainDigest;
    sha256 = toolchainSha256;
  };

  # Fixed-Output Derivation for NCS source
  ncsSource = pkgs.stdenv.mkDerivation {
    name = "ncs-source-${ncsVersion}";
    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = ncsHash;
    
    nativeBuildInputs = [ pkgs.git pkgs.python3Packages.west pkgs.cacert ];
    
    phases = [ "buildPhase" ];
    buildPhase = ''
      export HOME=$TMPDIR
      mkdir -p $out
      cd $out
      west init -m https://github.com/nrfconnect/sdk-nrf --mr ${ncsVersion}
      west update
      west manifest --resolve > resolved.yml
      cp resolved.yml nrf/west.yml
      west config zephyr.base zephyr
      find . -name ".git" -type d -exec rm -rf {} + || true
      find . -type f -name "*.cmake" -exec sed -i -e 's/''${ABSOLUTE_GIT_DIR}\/index//g' -e 's/''${ABSOLUTE_GIT_DIR}//g' -e 's/''${ZEPHYR_BASE}\/.git//g' -e 's/''${NRF_DIR}\/.git\/index//g' {} + || true
    '';
  };

in
pkgs.mkShell {
  nativeBuildInputs = [
    ociEnv
    (pkgs.writeShellScriptBin "west" ''
      if [ -z "$IN_OCI_SHELL" ]; then
        exec oci-shell /bin/sh -c '
          . /opt/toolchain-env.sh
          exec west "$@"
        ' _ "$@"
      else
        exec ${pkgs.python3Packages.west}/bin/west "$@"
      fi
    '')
  ];
  
  ZEPHYR_BASE = "${ncsSource}/zephyr";
  ZEPHYR_SDK_INSTALL_DIR = "/opt/zephyr-sdk";
  ZEPHYR_TOOLCHAIN_VARIANT = "zephyr";
}
