{ pkgs, buildOCIEnv }:
{ toolchainImageName, toolchainDigest, toolchainSha256 }:

let
  ociEnv = buildOCIEnv {
    imageName = toolchainImageName;
    imageDigest = toolchainDigest;
    sha256 = toolchainSha256;
  };

  wrapInOci = import ../internal/wrap-in-oci.nix { inherit pkgs; };

in
pkgs.mkShell {
  nativeBuildInputs = [
    ociEnv
    (wrapInOci {
      name = "idf.py";
      containerSetup = ''
        export IDF_PATH_FORCE=1
        . $IDF_PATH/export.sh > /dev/null 2>&1
      '';
      fallback = "/opt/esp/idf/tools/idf.py";
    })
  ];

  # We can optionally expose IDF_PATH for the host IDE to read
  IDF_PATH = "/opt/esp/idf";
  IDF_TOOLS_PATH = "/opt/esp";
}
